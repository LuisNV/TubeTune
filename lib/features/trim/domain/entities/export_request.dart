import 'export_format.dart';
import 'prepared_audio.dart';
import 'trim_selection.dart';

class ExportRequest {
  const ExportRequest({
    required this.audio,
    required this.selection,
    required this.format,
    required this.bitrateKbps,
    required this.outputDirectory,
    required this.fileName,
    required this.sourceUrl,
    this.videoHeight = 720,
    this.title = '',
    this.artist = '',
  });

  final PreparedAudio audio;

  /// Link gốc: cần để tải video khi xuất MP4.
  final String sourceUrl;
  final int? videoHeight;
  final TrimSelection selection;
  final ExportFormat format;
  final int bitrateKbps;
  final String outputDirectory;
  final String fileName;
  final String title;
  final String artist;
}

/// Kết quả trả về khi người dùng chọn "Thêm vào hàng đợi".
class TrimOutcome {
  const TrimOutcome({
    required this.selection,
    required this.format,
    required this.fileName,
    required this.outputDirectory,
    required this.bitrateKbps,
    this.videoHeight = 720,
  });

  final int? videoHeight;
  final TrimSelection selection;
  final ExportFormat format;
  final String fileName;
  final String outputDirectory;
  final int bitrateKbps;
}

/// Thông tin một file vừa xuất xong (để ghi lịch sử).
class ExportedClip {
  const ExportedClip({
    required this.path,
    required this.title,
    required this.bitrateKbps,
    required this.qualityLabel,
  });
  final String path;
  final String title;
  final int bitrateKbps;
  final String qualityLabel;
}
