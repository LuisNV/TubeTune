import 'dart:io';

import '../../domain/entities/managed_tool.dart';

enum ArchiveKind { none, zip, tarXz }

/// Một file cần tải: [url] (hoặc gói nén chứa file [entry]).
class ToolAsset {
  const ToolAsset(this.url, {required this.entry, this.archive = ArchiveKind.none, this.optional = false});

  final String url;

  /// Tên file chạy sau khi cài (vd. `ffmpeg`, `ffprobe.exe`).
  final String entry;
  final ArchiveKind archive;

  /// Lỗi khi tải file này không làm hỏng cả lần cài (vd. ffprobe).
  final bool optional;
}

/// Nguồn tải chính thức theo hệ điều hành và kiến trúc CPU.
/// Mỗi công cụ là danh sách *phương án*: thử lần lượt đến khi được.
abstract final class ToolSources {
  static const _ytdlp = 'https://github.com/yt-dlp/yt-dlp/releases/latest/download';
  static const _btbn = 'https://github.com/BtbN/FFmpeg-Builds/releases/download/latest';
  static const _riedl = 'https://ffmpeg.martin-riedl.de/redirect/latest/macos';
  static const _evermeet = 'https://evermeet.cx/ffmpeg/getrelease';

  static List<List<ToolAsset>> forTool(ManagedTool tool, {required String arch}) {
    final arm = arch.contains('arm') || arch.contains('aarch64');
    switch (tool) {
      case ManagedTool.ytDlp:
        final String url;
        if (Platform.isWindows) {
          url = '$_ytdlp/yt-dlp.exe';
        } else if (Platform.isMacOS) {
          url = '$_ytdlp/yt-dlp_macos';
        } else {
          url = arm ? '$_ytdlp/yt-dlp_linux_aarch64' : '$_ytdlp/yt-dlp_linux';
        }
        return [
          [ToolAsset(url, entry: Platform.isWindows ? 'yt-dlp.exe' : 'yt-dlp')],
        ];
      case ManagedTool.ffmpeg:
        if (Platform.isWindows) {
          const zip = '$_btbn/ffmpeg-master-latest-win64-gpl.zip';
          return [
            const [
              ToolAsset(zip, entry: 'ffmpeg.exe', archive: ArchiveKind.zip),
              ToolAsset(zip, entry: 'ffprobe.exe', archive: ArchiveKind.zip, optional: true),
            ],
          ];
        }
        if (Platform.isMacOS) {
          final cpu = arm ? 'arm64' : 'amd64';
          return [
            [
              ToolAsset('$_riedl/$cpu/release/ffmpeg.zip', entry: 'ffmpeg', archive: ArchiveKind.zip),
              ToolAsset(
                '$_riedl/$cpu/release/ffprobe.zip',
                entry: 'ffprobe',
                archive: ArchiveKind.zip,
                optional: true,
              ),
            ],
            // Dự phòng: bản Intel, chạy được trên Apple Silicon qua Rosetta.
            const [
              ToolAsset('$_evermeet/zip', entry: 'ffmpeg', archive: ArchiveKind.zip),
              ToolAsset('$_evermeet/ffprobe/zip', entry: 'ffprobe', archive: ArchiveKind.zip, optional: true),
            ],
          ];
        }
        final tar = arm
            ? '$_btbn/ffmpeg-master-latest-linuxarm64-gpl.tar.xz'
            : '$_btbn/ffmpeg-master-latest-linux64-gpl.tar.xz';
        return [
          [
            ToolAsset(tar, entry: 'ffmpeg', archive: ArchiveKind.tarXz),
            ToolAsset(tar, entry: 'ffprobe', archive: ArchiveKind.tarXz, optional: true),
          ],
        ];
    }
  }
}
