part of 'trim_cubit.dart';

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
  );
}
