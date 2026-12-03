import 'dart:async';

import '../../../../core/presentation/base_view_model.dart';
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

/// Hàm chọn thư mục do composition root cung cấp (từ feature settings).
typedef DirectoryPicker = Future<String?> Function(String? initial);

enum TrimPhase { preparing, ready, error }

class TrimViewModel extends BaseViewModel {
  TrimViewModel({
    required this.source,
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
       _saveDirectory = source.saveDirectory,
       _format = source.preferVideo ? ExportFormat.mp4 : ExportFormat.mp3,
       _videoHeight = source.videoHeight,
       _fileName = '${source.suggestedFileName} (cắt)' {
    final total = source.durationSeconds ?? 0;
    _selection = _initialSelection(total);
    _waveform = Waveform.placeholder(bars, total < 1 ? 1 : total);
    _subs
      ..add(
        _playback.playing.listen((v) {
          _playing = v;
          notify();
        }),
      )
      ..add(
        _playback.positionMs.listen((ms) {
          _positionMs = ms;
          notify();
        }),
      );
  }

  static const bars = 120;

  final TrimSource source;
  final PrepareTrimAudio _prepare;
  final LoadWaveform _loadWaveform;
  final ExportClip _exportClip;
  final PreviewPlayback _playback;
  final OpenExportedFile _openFile;
  final DirectoryPicker _pickDirectory;
  final _subs = <StreamSubscription<dynamic>>[];

  // ---- state -----------------------------------------------------------
  TrimPhase _phase = TrimPhase.preparing;
  TrimPhase get phase => _phase;

  double _prepareProgress = 0;
  double get prepareProgress => _prepareProgress;

  String? _error;
  String? get error => _error;

  PreparedAudio? _audio;
  bool get isReady => _audio != null;

  late Waveform _waveform;
  Waveform get waveform => _waveform;

  late TrimSelection _selection;
  TrimSelection get selection => _selection;

  ExportFormat _format;
  ExportFormat get format => _format;

  /// Chiều cao video khi xuất MP4, `null` = tốt nhất.
  int? _videoHeight;
  int? get videoHeight => _videoHeight;

  static const videoHeights = <int?>[480, 720, 1080, null];
  static String videoHeightLabel(int? h) => h == null ? 'Tốt nhất' : '${h}p';

  /// Nhạc chuông: khung cố định, kéo cả khung để chọn (như Instagram).
  bool get isFixedWindow => _format == ExportFormat.ringtone;

  String _fileName;
  String get fileName => _fileName;

  String _saveDirectory;
  String get saveDirectory => _saveDirectory;

  bool _playing = false;
  bool get playing => _playing;

  int _positionMs = 0;

  /// Vị trí đầu phát (0..1) hoặc `null` khi không phát.
  double? get playheadFraction => _playing ? (_positionMs / 1000 / _selection.total).clamp(0.0, 1.0) : null;

  bool _exporting = false;
  bool get exporting => _exporting;

  double _exportProgress = 0;
  double get exportProgress => _exportProgress;

  String? _lastExportPath;
  String? get lastExportPath => _lastExportPath;

  String? _message;
  String? get message => _message;
  void consumeMessage() => _message = null;

  // ---- derived labels ---------------------------------------------------
  String get startLabel => formatSeconds(_selection.start);
  String get endLabel => formatSeconds(_selection.end);
  String get totalLabel => formatSeconds(_selection.total);
  String get lengthLabel => formatSeconds(_selection.length);
  int get bitrateKbps => _format == ExportFormat.ringtone ? 256 : source.bitrateKbps;
  String labelFor(ExportFormat f) => f == ExportFormat.mp3 ? 'MP3 · ${source.bitrateKbps} kbps' : f.label;

  /// Ước tính: video theo bitrate trung bình của từng độ phân giải.
  String get sizeLabel {
    if (!_format.isVideo) return formatMegabytes(_selection.length * bitrateKbps * 1000 / 8);
    final videoKbps = switch (_videoHeight) {
      480 => 1200,
      720 => 2500,
      1080 => 5000,
      _ => 8000,
    };
    return formatMegabytes(_selection.length * (videoKbps + 192) * 1000 / 8);
  }

  String get dragHint => isFixedWindow
      ? 'Kéo cả khung ${_selection.length} giây để chọn đoạn nhạc chuông'
      : 'Kéo hai tay cầm để đổi điểm đầu/cuối, kéo giữa khung để dời cả đoạn';

  List<String> get axisLabels {
    final t = _selection.total;
    return [for (var i = 0; i <= 4; i++) formatSeconds((t * i / 4).round())];
  }

  String? get validationError =>
      ExportClip.validate(_request(const PreparedAudio(path: '', durationSeconds: 0)))?.message;

  // ---- actions ----------------------------------------------------------
  Future<void> init() async {
    _phase = TrimPhase.preparing;
    _error = null;
    _prepareProgress = 0;
    notify();

    final prepared = await _prepare(
      source.url,
      onProgress: (p) {
        _prepareProgress = p;
        notify();
      },
    );
    if (isDisposed) return;
    final audio = prepared.valueOrNull;
    if (audio == null) {
      _phase = TrimPhase.error;
      _error = prepared.failureOrNull?.message;
      notify();
      return;
    }
    _audio = audio;
    if (audio.durationSeconds != _selection.total) {
      _selection = _initialSelection(audio.durationSeconds);
    }
    final wave = await _loadWaveform(audio, bars: bars);
    if (isDisposed) return;
    _waveform = wave.valueOrNull ?? Waveform.placeholder(bars, audio.durationSeconds);
    _phase = TrimPhase.ready;
    notify();
  }

  Future<void> togglePlay() async {
    final audio = _audio;
    if (audio == null) return;
    if (_playing) {
      await _playback.pause();
    } else {
      await _playback.play(audio.path, _selection.start, _selection.end);
    }
  }

  void nudgeStart(int delta) => _setSelection(_selection.withStart(_selection.start + delta));
  void nudgeEnd(int delta) => _setSelection(_selection.withEnd(_selection.end + delta));
  void setStartFraction(double f) => _setSelection(_selection.withStart((f * _selection.total).round()));
  void setEndFraction(double f) => _setSelection(_selection.withEnd((f * _selection.total).round()));

  /// Dời cả khung để bắt đầu tại vị trí [f] (0..1), giữ nguyên độ dài.
  void moveToFraction(double f) => _setSelection(_selection.moveTo((f * _selection.total).round()));

  /// Gõ thời điểm bắt đầu (`1:05`, `65`…). Trả về lỗi hoặc `null` nếu hợp lệ.
  String? setStartText(String text) {
    final v = parseTimecode(text);
    if (v == null) return 'Thời gian không hợp lệ (vd. 1:05)';
    if (v >= _selection.total) return 'Vượt quá độ dài video (${formatSeconds(_selection.total)})';
    // Nhạc chuông hoặc khi điểm đầu vượt điểm cuối: dời cả khung.
    _setSelection(isFixedWindow || v >= _selection.end ? _selection.moveTo(v) : _selection.withStart(v));
    return null;
  }

  /// Gõ thời điểm kết thúc. Trả về lỗi hoặc `null` nếu hợp lệ.
  String? setEndText(String text) {
    final v = parseTimecode(text);
    if (v == null) return 'Thời gian không hợp lệ (vd. 2:30)';
    if (v > _selection.total) return 'Vượt quá độ dài video (${formatSeconds(_selection.total)})';
    if (v <= _selection.start) {
      if (!isFixedWindow) return 'Điểm kết thúc phải sau điểm bắt đầu (${formatSeconds(_selection.start)})';
      _setSelection(_selection.moveTo(v - _selection.length));
      return null;
    }
    _setSelection(_selection.withEnd(v));
    return null;
  }

  void setFadeIn(bool v) => _setSelection(_selection.withFades(fadeIn: v));
  void setFadeOut(bool v) => _setSelection(_selection.withFades(fadeOut: v));
  void reset() => _setSelection(_selection.reset());

  void setFormat(ExportFormat f) {
    final wasFixed = isFixedWindow;
    _format = f;
    final max = f.maxSeconds;
    if (max != null && !wasFixed) {
      // Vào chế độ nhạc chuông: khung cố định [max] giây, kéo cả khung để chọn.
      _setSelection(_selection.withLength(max));
    } else {
      notify();
    }
  }

  void setVideoHeight(int? h) {
    _videoHeight = h;
    notify();
  }

  void editFileName(String v) => _fileName = v;

  Future<void> changeDirectory() async {
    final dir = await _pickDirectory(_saveDirectory);
    if (dir == null) return;
    _saveDirectory = dir;
    notify();
  }

  /// "Cắt & tải về máy": xuất ngay từ file đã chuẩn bị.
  Future<void> exportNow() async {
    final audio = _audio;
    if (audio == null || _exporting) return;
    await _playback.pause();
    _exporting = true;
    _exportProgress = 0;
    notify();
    final r = await _exportClip(
      _request(audio),
      onProgress: (p) {
        _exportProgress = p;
        notify();
      },
    );
    if (isDisposed) return;
    _exporting = false;
    r.fold((f) => _message = f.message, (path) {
      _lastExportPath = path;
      _message = 'Đã lưu: $path';
    });
    notify();
  }

  /// "Thêm vào hàng đợi": trả kết quả cho màn hình gọi tới; `null` nếu không hợp lệ.
  TrimOutcome? buildOutcome() {
    final err = validationError;
    if (err != null) {
      _message = err;
      notify();
      return null;
    }
    _playback.pause();
    return TrimOutcome(
      selection: _selection,
      format: _format,
      fileName: _fileName,
      outputDirectory: _saveDirectory,
      bitrateKbps: bitrateKbps,
      videoHeight: _videoHeight,
    );
  }

  Future<void> openLastExport() async {
    final p = _lastExportPath;
    if (p == null) return;
    final r = await _openFile(p);
    _message = r.failureOrNull?.message;
    if (_message != null) notify();
  }

  // ---- helpers ----------------------------------------------------------
  TrimSelection _initialSelection(int total) {
    final full = TrimSelection.full(total);
    // Mặc định chọn khoảng giữa bài (≈ 25% → 45%) như thiết kế.
    if (full.total < 20) return full;
    return full.withEnd((full.total * 0.45).round()).withStart((full.total * 0.19).round());
  }

  void _setSelection(TrimSelection s) {
    final max = _format.maxSeconds;
    _selection = (max != null && s.length > max) ? s.withLength(max) : s;
    _playback.updateRange(_selection.start, _selection.end);
    // Đang nghe thử mà đầu phát nằm ngoài đoạn mới: phát lại từ điểm bắt đầu.
    final audio = _audio;
    final pos = _positionMs ~/ 1000;
    if (_playing && audio != null && (pos < _selection.start || pos >= _selection.end)) {
      _playback.play(audio.path, _selection.start, _selection.end);
    }
    notify();
  }

  ExportRequest _request(PreparedAudio audio) => ExportRequest(
    audio: audio,
    selection: _selection,
    format: _format,
    bitrateKbps: bitrateKbps,
    outputDirectory: _saveDirectory,
    fileName: _fileName,
    title: source.title,
    artist: source.channel,
    sourceUrl: source.url,
    videoHeight: _videoHeight,
  );

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _playback.dispose();
    super.dispose();
  }
}
