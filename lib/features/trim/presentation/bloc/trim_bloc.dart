import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/presentation/ui_message.dart';
import '../../../../core/utils/time_format.dart';
import '../../domain/entities/export_format.dart';
import '../../domain/entities/export_request.dart';
import '../../domain/entities/prepared_audio.dart';
import '../../domain/entities/trim_chapter.dart';
import '../../domain/entities/trim_selection.dart';
import '../../domain/entities/trim_source.dart';
import '../../domain/entities/waveform.dart';
import '../../domain/usecases/export_clip.dart';
import '../../domain/usecases/load_waveform.dart';
import '../../domain/usecases/open_exported_file.dart';
import '../../domain/usecases/prepare_trim_audio.dart';
import '../../domain/usecases/preview_playback.dart';

part 'trim_event.dart';
part 'trim_state.dart';

/// Hàm chọn thư mục do composition root cung cấp (từ feature settings).
typedef DirectoryPicker = Future<String?> Function(String? initial);

/// Màn hình Cắt đoạn.
///
/// Dùng Bloc vì nhiều nguồn sự kiện chạy song song: người dùng kéo/gõ, trình phát
/// báo vị trí liên tục, tải audio và xuất file chạy lâu. Mỗi loại event có cách xử lý riêng:
/// - [TrimStarted] `restartable()`: bấm "Thử lại" huỷ lần tải trước.
/// - [TrimExportRequested], [TrimDirectoryChangeRequested] `droppable()`: không chạy chồng.
/// - [TrimPlayToggled] `sequential()`: phát/dừng theo đúng thứ tự bấm.
class TrimBloc extends Bloc<TrimEvent, TrimState> {
  TrimBloc({
    required TrimSource source,
    required PrepareTrimAudio prepare,
    required LoadWaveform loadWaveform,
    required ExportClip exportClip,
    required PreviewPlayback playback,
    required OpenExportedFile openFile,
    required DirectoryPicker pickDirectory,
  }) : _prepare = prepare,
       _loadWaveform = loadWaveform,
       _exportClip = exportClip,
       _playback = playback,
       _openFile = openFile,
       _pickDirectory = pickDirectory,
       super(_initialState(source)) {
    on<TrimStarted>(_onStarted, transformer: restartable());
    on<TrimPlayToggled>(_onPlayToggled, transformer: sequential());
    on<_PlayingChanged>((e, emit) => emit(state.copyWith(playing: e.playing)));
    on<_PositionChanged>((e, emit) => emit(state.copyWith(positionMs: e.ms)));
    on<TrimSelectionEvent>((e, emit) => _applySelection(e.apply(state), emit));
    on<TrimFormatChanged>(_onFormatChanged);
    on<TrimVideoHeightChanged>((e, emit) => emit(state.copyWith(videoHeight: e.height)));
    on<TrimFileNameChanged>((e, emit) => emit(state.copyWith(fileName: e.name)));
    on<TrimDirectoryChangeRequested>(_onDirectoryChange, transformer: droppable());
    on<TrimExportRequested>(_onExport, transformer: droppable());
    on<TrimQueueRequested>(_onQueueRequested);
    on<TrimOpenLastExportRequested>(_onOpenLastExport);

    _subs
      ..add(_playback.playing.listen((v) => add(_PlayingChanged(v))))
      ..add(_playback.positionMs.listen((ms) => add(_PositionChanged(ms))));
  }

  static const bars = 120;

  final PrepareTrimAudio _prepare;
  final LoadWaveform _loadWaveform;
  final ExportClip _exportClip;
  final PreviewPlayback _playback;
  final OpenExportedFile _openFile;
  final DirectoryPicker _pickDirectory;
  final _subs = <StreamSubscription<dynamic>>[];

  /// File audio đã chuẩn bị (chi tiết của tầng data, không nằm trong state hiển thị).
  PreparedAudio? _audio;

  static TrimState _initialState(TrimSource source) {
    final total = source.durationSeconds ?? 0;
    return TrimState(
      source: source,
      waveform: Waveform.placeholder(bars, total < 1 ? 1 : total),
      selection: _initialSelection(total, source),
      format: source.preferVideo ? ExportFormat.mp4 : ExportFormat.mp3,
      videoHeight: source.videoHeight,
      fileName: '${source.suggestedFileName} (cắt)',
      saveDirectory: source.saveDirectory,
    );
  }

  static TrimSelection _initialSelection(int total, TrimSource source) {
    final full = TrimSelection.full(total);
    final chapter = source.initialChapter;
    if (chapter != null && chapter < source.chapters.length) {
      return chapterSelection(full, source.chapters[chapter]);
    }
    // Mặc định chọn khoảng giữa bài (≈ 19% → 45%) như thiết kế.
    if (full.total < 20) return full;
    return full.withEnd((full.total * 0.45).round()).withStart((full.total * 0.19).round());
  }

  // ---- tải audio & nghe thử -------------------------------------------------

  Future<void> _onStarted(TrimStarted e, Emitter<TrimState> emit) async {
    emit(state.copyWith(phase: TrimPhase.preparing, error: null, prepareProgress: 0));

    final prepared = await _prepare(
      state.source.url,
      onProgress: (p) {
        if (!emit.isDone) emit(state.copyWith(prepareProgress: p));
      },
    );
    if (emit.isDone) return;
    final audio = prepared.valueOrNull;
    if (audio == null) {
      emit(state.copyWith(phase: TrimPhase.error, error: prepared.failureOrNull?.message));
      return;
    }
    _audio = audio;
    final selection = audio.durationSeconds != state.selection.total
        ? _initialSelection(audio.durationSeconds, state.source)
        : state.selection;
    final wave = await _loadWaveform(audio, bars: bars);
    if (emit.isDone) return;
    emit(
      state.copyWith(
        isReady: true,
        selection: selection,
        waveform: wave.valueOrNull ?? Waveform.placeholder(bars, audio.durationSeconds),
        phase: TrimPhase.ready,
      ),
    );
  }

  Future<void> _onPlayToggled(TrimPlayToggled e, Emitter<TrimState> emit) async {
    final audio = _audio;
    if (audio == null) return;
    if (state.playing) {
      await _playback.pause();
    } else {
      await _playback.play(audio.path, state.selection.start, state.selection.end);
    }
  }

  // ---- chọn đoạn ----------------------------------------------------------

  /// Áp khoảng chọn mới: giới hạn độ dài theo định dạng, cập nhật trình phát.
  void _applySelection(TrimSelection s, Emitter<TrimState> emit) {
    final max = state.format.maxSeconds;
    final next = (max != null && s.length > max) ? s.withLength(max) : s;
    _playback.updateRange(next.start, next.end);
    // Đang nghe thử mà đầu phát nằm ngoài đoạn mới: phát lại từ điểm bắt đầu.
    final audio = _audio;
    final pos = state.positionMs ~/ 1000;
    if (state.playing && audio != null && (pos < next.start || pos >= next.end)) {
      _playback.play(audio.path, next.start, next.end);
    }
    emit(state.copyWith(selection: next));
  }

  void _onFormatChanged(TrimFormatChanged e, Emitter<TrimState> emit) {
    final wasFixed = state.isFixedWindow;
    emit(state.copyWith(format: e.format));
    final max = e.format.maxSeconds;
    // Vào chế độ nhạc chuông: khung cố định [max] giây, kéo cả khung để chọn.
    if (max != null && !wasFixed) _applySelection(state.selection.withLength(max), emit);
  }

  // ---- xuất file ----------------------------------------------------------

  Future<void> _onDirectoryChange(TrimDirectoryChangeRequested e, Emitter<TrimState> emit) async {
    final dir = await _pickDirectory(state.saveDirectory);
    if (dir != null && !emit.isDone) emit(state.copyWith(saveDirectory: dir));
  }

  Future<void> _onExport(TrimExportRequested e, Emitter<TrimState> emit) async {
    final audio = _audio;
    if (audio == null) return;
    await _playback.pause();
    emit(state.copyWith(exporting: true, exportProgress: 0));
    final r = await _exportClip(
      state.request(audio),
      onProgress: (p) {
        if (!emit.isDone) emit(state.copyWith(exportProgress: p));
      },
    );
    if (emit.isDone) return;
    emit(
      r.fold(
        (f) => state.copyWith(exporting: false, message: UiMessage(f.message)),
        (path) => state.copyWith(exporting: false, lastExportPath: path, message: UiMessage('Đã lưu: $path')),
      ),
    );
  }

  void _onQueueRequested(TrimQueueRequested e, Emitter<TrimState> emit) {
    final err = state.validationError;
    if (err != null) {
      emit(state.copyWith(message: UiMessage(err)));
      return;
    }
    _playback.pause();
    emit(
      state.copyWith(
        outcome: TrimOutcome(
          selection: state.selection,
          format: state.format,
          fileName: state.fileName,
          outputDirectory: state.saveDirectory,
          bitrateKbps: state.bitrateKbps,
          videoHeight: state.videoHeight,
        ),
      ),
    );
  }

  Future<void> _onOpenLastExport(TrimOpenLastExportRequested e, Emitter<TrimState> emit) async {
    final p = state.lastExportPath;
    if (p == null) return;
    final msg = (await _openFile(p)).failureOrNull?.message;
    if (msg != null && !emit.isDone) emit(state.copyWith(message: UiMessage(msg)));
  }

  @override
  Future<void> close() {
    for (final s in _subs) {
      s.cancel();
    }
    _playback.dispose();
    return super.close();
  }
}
