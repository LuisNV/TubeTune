part of 'trim_bloc.dart';

enum TrimPhase { preparing, ready, error }

class TrimState {
  const TrimState({
    required this.source,
    required this.waveform,
    required this.selection,
    required this.format,
    required this.videoHeight,
    required this.fileName,
    required this.saveDirectory,
    this.phase = TrimPhase.preparing,
    this.prepareProgress = 0,
    this.error,
    this.isReady = false,
    this.playing = false,
    this.positionMs = 0,
    this.exporting = false,
    this.exportProgress = 0,
    this.lastExportPath,
    this.message,
    this.outcome,
  });

  final TrimSource source;
  final TrimPhase phase;
  final double prepareProgress;
  final String? error;

  /// Đã có file audio để nghe thử và xuất ngay.
  final bool isReady;
  final Waveform waveform;
  final TrimSelection selection;
  final ExportFormat format;

  /// Chiều cao video khi xuất MP4, `null` = tốt nhất.
  final int? videoHeight;
  final String fileName;
  final String saveDirectory;
  final bool playing;
  final int positionMs;
  final bool exporting;
  final double exportProgress;
  final String? lastExportPath;
  final UiMessage? message;

  /// Kết quả "Thêm vào hàng đợi" (hiệu ứng một lần): màn hình nghe được thì đóng lại.
  final TrimOutcome? outcome;

  List<TrimChapter> get chapters => source.chapters;

  /// Phân cảnh trùng đúng khoảng đang chọn, hoặc `null`.
  int? get selectedChapter {
    for (final (i, c) in chapters.indexed) {
      if (c.start == selection.start && c.end == selection.end) return i;
    }
    return null;
  }

  static const videoHeights = <int?>[480, 720, 1080, null];
  static String videoHeightLabel(int? h) => h == null ? 'Tốt nhất' : '${h}p';

  /// Nhạc chuông: khung cố định, kéo cả khung để chọn (như Instagram).
  bool get isFixedWindow => format == ExportFormat.ringtone;

  /// Vị trí đầu phát (0..1) hoặc `null` khi không phát.
  double? get playheadFraction => playing ? (positionMs / 1000 / selection.total).clamp(0.0, 1.0) : null;

  String get startLabel => formatSeconds(selection.start);
  String get endLabel => formatSeconds(selection.end);
  String get totalLabel => formatSeconds(selection.total);
  String get lengthLabel => formatSeconds(selection.length);
  int get bitrateKbps => format == ExportFormat.ringtone ? 256 : source.bitrateKbps;
  String labelFor(ExportFormat f) => f == ExportFormat.mp3 ? 'MP3 · ${source.bitrateKbps} kbps' : f.label;

  /// Ước tính: video theo bitrate trung bình của từng độ phân giải.
  String get sizeLabel {
    if (!format.isVideo) return formatMegabytes(selection.length * bitrateKbps * 1000 / 8);
    final videoKbps = switch (videoHeight) {
      480 => 1200,
      720 => 2500,
      1080 => 5000,
      _ => 8000,
    };
    return formatMegabytes(selection.length * (videoKbps + 192) * 1000 / 8);
  }

  String get dragHint => isFixedWindow
      ? 'Kéo cả khung ${selection.length} giây để chọn đoạn nhạc chuông'
      : 'Kéo hai tay cầm để đổi điểm đầu/cuối, kéo giữa khung để dời cả đoạn';

  List<String> get axisLabels {
    final t = selection.total;
    return [for (var i = 0; i <= 4; i++) formatSeconds((t * i / 4).round())];
  }

  ExportRequest request(PreparedAudio audio) => ExportRequest(
    audio: audio,
    selection: selection,
    format: format,
    bitrateKbps: bitrateKbps,
    outputDirectory: saveDirectory,
    fileName: fileName,
    title: source.title,
    artist: source.channel,
    sourceUrl: source.url,
    videoHeight: videoHeight,
  );

  // ---- gõ thời gian ----------------------------------------------------

  /// Lỗi của chữ gõ ở ô Bắt đầu, `null` nếu hợp lệ.
  String? checkStartText(String text) {
    final v = parseTimecode(text);
    if (v == null) return 'Thời gian không hợp lệ (vd. 1:05)';
    if (v >= selection.total) return 'Vượt quá độ dài video (${formatSeconds(selection.total)})';
    return null;
  }

  /// Lỗi của chữ gõ ở ô Kết thúc, `null` nếu hợp lệ.
  String? checkEndText(String text) {
    final v = parseTimecode(text);
    if (v == null) return 'Thời gian không hợp lệ (vd. 2:30)';
    if (v > selection.total) return 'Vượt quá độ dài video (${formatSeconds(selection.total)})';
    if (v <= selection.start && !isFixedWindow) {
      return 'Điểm kết thúc phải sau điểm bắt đầu (${formatSeconds(selection.start)})';
    }
    return null;
  }

  /// Khoảng chọn sau khi gõ điểm bắt đầu; `null` nếu chữ không hợp lệ.
  TrimSelection? selectionForStartText(String text) {
    if (checkStartText(text) != null) return null;
    final v = parseTimecode(text)!;
    // Nhạc chuông hoặc khi điểm đầu vượt điểm cuối: dời cả khung.
    return isFixedWindow || v >= selection.end ? selection.moveTo(v) : selection.withStart(v);
  }

  /// Khoảng chọn sau khi gõ điểm kết thúc; `null` nếu chữ không hợp lệ.
  TrimSelection? selectionForEndText(String text) {
    if (checkEndText(text) != null) return null;
    final v = parseTimecode(text)!;
    // Nhạc chuông: kết thúc trước điểm đầu thì dời cả khung về trước.
    if (v <= selection.start) return selection.moveTo(v - selection.length);
    return selection.withEnd(v);
  }

  String? get validationError =>
      ExportClip.validate(request(const PreparedAudio(path: '', durationSeconds: 0)))?.message;

  TrimState copyWith({
    TrimPhase? phase,
    double? prepareProgress,
    Object? error = keep,
    bool? isReady,
    Waveform? waveform,
    TrimSelection? selection,
    ExportFormat? format,
    Object? videoHeight = keep,
    String? fileName,
    String? saveDirectory,
    bool? playing,
    int? positionMs,
    bool? exporting,
    double? exportProgress,
    String? lastExportPath,
    UiMessage? message,
    TrimOutcome? outcome,
  }) => TrimState(
    source: source,
    phase: phase ?? this.phase,
    prepareProgress: prepareProgress ?? this.prepareProgress,
    error: error == keep ? this.error : error as String?,
    isReady: isReady ?? this.isReady,
    waveform: waveform ?? this.waveform,
    selection: selection ?? this.selection,
    format: format ?? this.format,
    videoHeight: videoHeight == keep ? this.videoHeight : videoHeight as int?,
    fileName: fileName ?? this.fileName,
    saveDirectory: saveDirectory ?? this.saveDirectory,
    playing: playing ?? this.playing,
    positionMs: positionMs ?? this.positionMs,
    exporting: exporting ?? this.exporting,
    exportProgress: exportProgress ?? this.exportProgress,
    lastExportPath: lastExportPath ?? this.lastExportPath,
    message: message ?? this.message,
    outcome: outcome ?? this.outcome,
  );
}
