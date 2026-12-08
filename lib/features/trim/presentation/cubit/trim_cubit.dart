import 'dart:async';

import '../../../../core/presentation/safe_cubit.dart';
import '../../../../core/presentation/ui_message.dart';
import '../../../../core/utils/time_format.dart';
import '../../domain/entities/export_format.dart';
import '../../domain/entities/export_request.dart';
import '../../domain/entities/prepared_audio.dart';
import '../../domain/entities/trim_selection.dart';
import '../../domain/entities/trim_source.dart';
import '../../domain/entities/waveform.dart';
import '../../domain/usecases/export_clip.dart';
import '../../domain/usecases/load_waveform.dart';
import '../../domain/usecases/open_exported_file.dart';
import '../../domain/usecases/prepare_trim_audio.dart';
import '../../domain/usecases/preview_playback.dart';

part 'trim_state.dart';

/// Hàm chọn thư mục do composition root cung cấp (từ feature settings).
typedef DirectoryPicker = Future<String?> Function(String? initial);

class TrimCubit extends SafeCubit<TrimState> {
  TrimCubit({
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
    _subs
      ..add(_playback.playing.listen((v) => safeEmit(state.copyWith(playing: v))))
      ..add(_playback.positionMs.listen((ms) => safeEmit(state.copyWith(positionMs: ms))));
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
      selection: _initialSelection(total),
      format: source.preferVideo ? ExportFormat.mp4 : ExportFormat.mp3,
      videoHeight: source.videoHeight,
      fileName: '${source.suggestedFileName} (cắt)',
      saveDirectory: source.saveDirectory,
    );
  }

  static TrimSelection _initialSelection(int total) {
    final full = TrimSelection.full(total);
    // Mặc định chọn khoảng giữa bài (≈ 19% → 45%) như thiết kế.
    if (full.total < 20) return full;
    return full.withEnd((full.total * 0.45).round()).withStart((full.total * 0.19).round());
  }

  void _say(String text) => safeEmit(state.copyWith(message: UiMessage(text)));

  // ---- actions ----------------------------------------------------------
  Future<void> init() async {
    safeEmit(state.copyWith(phase: TrimPhase.preparing, error: null, prepareProgress: 0));

    final prepared = await _prepare(
      state.source.url,
      onProgress: (p) => safeEmit(state.copyWith(prepareProgress: p)),
    );
    if (isClosed) return;
    final audio = prepared.valueOrNull;
    if (audio == null) {
      safeEmit(state.copyWith(phase: TrimPhase.error, error: prepared.failureOrNull?.message));
      return;
    }
    _audio = audio;
    final selection = audio.durationSeconds != state.selection.total
        ? _initialSelection(audio.durationSeconds)
        : state.selection;
    final wave = await _loadWaveform(audio, bars: bars);
    if (isClosed) return;
    safeEmit(
      state.copyWith(
        isReady: true,
        selection: selection,
        waveform: wave.valueOrNull ?? Waveform.placeholder(bars, audio.durationSeconds),
        phase: TrimPhase.ready,
      ),
    );
  }

  Future<void> togglePlay() async {
    final audio = _audio;
    if (audio == null) return;
    if (state.playing) {
      await _playback.pause();
    } else {
      await _playback.play(audio.path, state.selection.start, state.selection.end);
    }
  }

  TrimSelection get _sel => state.selection;

  void nudgeStart(int delta) => _setSelection(_sel.withStart(_sel.start + delta));
  void nudgeEnd(int delta) => _setSelection(_sel.withEnd(_sel.end + delta));
  void setStartFraction(double f) => _setSelection(_sel.withStart((f * _sel.total).round()));
  void setEndFraction(double f) => _setSelection(_sel.withEnd((f * _sel.total).round()));

  /// Dời cả khung để bắt đầu tại vị trí [f] (0..1), giữ nguyên độ dài.
  void moveToFraction(double f) => _setSelection(_sel.moveTo((f * _sel.total).round()));

  /// Gõ thời điểm bắt đầu (`1:05`, `65`…). Trả về lỗi hoặc `null` nếu hợp lệ.
  String? setStartText(String text) {
    final v = parseTimecode(text);
    if (v == null) return 'Thời gian không hợp lệ (vd. 1:05)';
    if (v >= _sel.total) return 'Vượt quá độ dài video (${formatSeconds(_sel.total)})';
    // Nhạc chuông hoặc khi điểm đầu vượt điểm cuối: dời cả khung.
    _setSelection(state.isFixedWindow || v >= _sel.end ? _sel.moveTo(v) : _sel.withStart(v));
    return null;
  }

  /// Gõ thời điểm kết thúc. Trả về lỗi hoặc `null` nếu hợp lệ.
  String? setEndText(String text) {
    final v = parseTimecode(text);
    if (v == null) return 'Thời gian không hợp lệ (vd. 2:30)';
    if (v > _sel.total) return 'Vượt quá độ dài video (${formatSeconds(_sel.total)})';
    if (v <= _sel.start) {
      if (!state.isFixedWindow) {
        return 'Điểm kết thúc phải sau điểm bắt đầu (${formatSeconds(_sel.start)})';
      }
      _setSelection(_sel.moveTo(v - _sel.length));
      return null;
    }
    _setSelection(_sel.withEnd(v));
    return null;
  }

  void setFadeIn(bool v) => _setSelection(_sel.withFades(fadeIn: v));
  void setFadeOut(bool v) => _setSelection(_sel.withFades(fadeOut: v));
  void reset() => _setSelection(_sel.reset());

  void setFormat(ExportFormat f) {
    final wasFixed = state.isFixedWindow;
    safeEmit(state.copyWith(format: f));
    final max = f.maxSeconds;
    // Vào chế độ nhạc chuông: khung cố định [max] giây, kéo cả khung để chọn.
    if (max != null && !wasFixed) _setSelection(_sel.withLength(max));
  }

  void setVideoHeight(int? h) => safeEmit(state.copyWith(videoHeight: h));

  void editFileName(String v) => safeEmit(state.copyWith(fileName: v));

  Future<void> changeDirectory() async {
    final dir = await _pickDirectory(state.saveDirectory);
    if (dir != null) safeEmit(state.copyWith(saveDirectory: dir));
  }

  /// "Cắt & tải về máy": xuất ngay từ file đã chuẩn bị.
  Future<void> exportNow() async {
    final audio = _audio;
    if (audio == null || state.exporting) return;
    await _playback.pause();
    safeEmit(state.copyWith(exporting: true, exportProgress: 0));
    final r = await _exportClip(
      state.request(audio),
      onProgress: (p) => safeEmit(state.copyWith(exportProgress: p)),
    );
    if (isClosed) return;
    safeEmit(
      r.fold(
        (f) => state.copyWith(exporting: false, message: UiMessage(f.message)),
        (path) => state.copyWith(exporting: false, lastExportPath: path, message: UiMessage('Đã lưu: $path')),
      ),
    );
  }

  /// "Thêm vào hàng đợi": trả kết quả cho màn hình gọi tới; `null` nếu không hợp lệ.
  TrimOutcome? buildOutcome() {
    final err = state.validationError;
    if (err != null) {
      _say(err);
      return null;
    }
    _playback.pause();
    return TrimOutcome(
      selection: _sel,
      format: state.format,
      fileName: state.fileName,
      outputDirectory: state.saveDirectory,
      bitrateKbps: state.bitrateKbps,
      videoHeight: state.videoHeight,
    );
  }

  Future<void> openLastExport() async {
    final p = state.lastExportPath;
    if (p == null) return;
    final msg = (await _openFile(p)).failureOrNull?.message;
    if (msg != null) _say(msg);
  }

  void _setSelection(TrimSelection s) {
    final max = state.format.maxSeconds;
    final next = (max != null && s.length > max) ? s.withLength(max) : s;
    _playback.updateRange(next.start, next.end);
    // Đang nghe thử mà đầu phát nằm ngoài đoạn mới: phát lại từ điểm bắt đầu.
    final audio = _audio;
    final pos = state.positionMs ~/ 1000;
    if (state.playing && audio != null && (pos < next.start || pos >= next.end)) {
      _playback.play(audio.path, next.start, next.end);
    }
    safeEmit(state.copyWith(selection: next));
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
