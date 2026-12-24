import 'dart:convert';

import '../error/exceptions.dart';
import 'process_runner.dart';
import 'tool_paths.dart';

/// Tiến độ đọc được từ output của yt-dlp.
class YtDlpProgress {
  const YtDlpProgress({this.percent, this.phase = YtDlpPhase.downloading});
  final double? percent; // 0..1
  final YtDlpPhase phase;
}

enum YtDlpPhase { downloading, converting }

/// Client dùng chung cho mọi feature cần yt-dlp.
class YtDlpClient {
  YtDlpClient(this._runner, this._paths);

  final ProcessRunner _runner;
  final ToolPaths _paths;

  static final _percent = RegExp(r'\[download\]\s+(\d+(?:\.\d+)?)%');

  List<String> get _cookieArgs {
    final browser = _paths.cookiesFromBrowser.trim();
    return browser.isEmpty ? const [] : ['--cookies-from-browser', browser];
  }

  /// YouTube yêu cầu đăng nhập để xác nhận không phải bot.
  static bool isBotCheck(String message) {
    final m = message.toLowerCase();
    return m.contains('confirm you') && m.contains('not a bot') || m.contains('sign in to confirm');
  }

  /// Lỗi yt-dlp không đọc được cookies của trình duyệt đã chọn.
  static bool isCookieError(String message) {
    final m = message.toLowerCase();
    return m.contains('cookies database') ||
        m.contains('could not copy') && m.contains('cookie') ||
        m.contains('failed to decrypt') ||
        m.contains('operation not permitted') && m.contains('cookie');
  }

  static const cookieHint =
      'Không đọc được đăng nhập YouTube từ trình duyệt đã chọn (trình duyệt chưa cài, chưa mở lần nào '
      'hoặc chưa được cấp quyền). Vào Cài đặt chọn trình duyệt bạn đang đăng nhập YouTube.';

  /// Đổi lỗi yt-dlp thường gặp sang thông báo dễ hiểu.
  static String friendlyError(String message) {
    if (isBotCheck(message)) return botCheckHint;
    if (isCookieError(message)) return cookieHint;
    return message;
  }

  static const botCheckHint =
      'YouTube yêu cầu xác nhận không phải bot. Vào Cài đặt → "Dùng đăng nhập YouTube từ trình duyệt", '
      'chọn trình duyệt bạn đã đăng nhập YouTube rồi thử lại.';

  /// Lấy metadata JSON (playlist được trả về dạng phẳng).
  Future<Map<String, dynamic>> fetchJson(String url) async {
    final out = await _runner.run(_paths.ytDlp, [
      ..._cookieArgs,
      '--dump-single-json',
      '--flat-playlist',
      '--no-warnings',
      '--skip-download',
      // Lấy tên phân cảnh (và nội dung YouTube tự dịch) bằng tiếng Việt như trên trình duyệt.
      '--extractor-args',
      'youtube:lang=vi',
      url,
    ]);
    if (out.exitCode != 0) {
      final err = out.stderr
          .split('\n')
          .where((l) => l.startsWith('ERROR'))
          .map((l) => l.replaceFirst(RegExp(r'^ERROR:\s*'), ''))
          .join('\n');
      throw ProcessException(err.isEmpty ? out.stderr.trim() : err, exitCode: out.exitCode);
    }
    return jsonDecode(out.stdout) as Map<String, dynamic>;
  }

  /// Bắt đầu tải. [args] là tham số riêng của feature; client tự thêm
  /// tham số in tiến độ và in đường dẫn file cuối cùng.
  /// [streams]: số luồng sẽ tải (video + audio = 2) để gộp tiến độ.
  Future<YtDlpJob> start(String url, List<String> args, {int streams = 1}) async {
    final process = await _runner.start(_paths.ytDlp, [
      ..._cookieArgs,
      '--newline',
      '--no-colors',
      '--no-playlist',
      '--ffmpeg-location',
      ProcessRunner.resolve(_paths.ffmpeg),
      '--print',
      'after_move:TT_FILE:%(filepath)s',
      '--progress',
      ...args,
      url,
    ]);
    return YtDlpJob._(process, streams);
  }
}

/// Một lượt tải đang chạy.
class YtDlpJob {
  YtDlpJob._(this._process, this._streams) {
    _process.lines.listen((line) {
      if (line.startsWith('TT_FILE:')) {
        _filePath = line.substring('TT_FILE:'.length).trim();
      }
    });
  }

  final RunningProcess _process;
  final int _streams;
  String? _filePath;

  static const _convertTags = [
    '[ExtractAudio]',
    '[Metadata]',
    '[EmbedThumbnail]',
    '[ThumbnailsConvertor]',
    '[Merger]',
    '[VideoConvertor]',
    '[FixupM4a]',
    '[FixupM3u8]',
  ];

  Stream<YtDlpProgress> get progress {
    var index = 0;
    var last = 0.0;
    return _process.lines
        .map<YtDlpProgress?>((line) {
          if (line.startsWith('[download] Destination:') && last > 0) {
            // Bắt đầu luồng tiếp theo (vd. audio sau video).
            index = (index + 1).clamp(0, _streams - 1);
            last = 0;
          }
          final m = YtDlpClient._percent.firstMatch(line);
          if (m != null) {
            last = double.parse(m.group(1)!) / 100;
            return YtDlpProgress(percent: (index + last) / _streams);
          }
          if (_convertTags.any(line.startsWith)) {
            return const YtDlpProgress(phase: YtDlpPhase.converting);
          }
          return null;
        })
        .where((p) => p != null)
        .cast<YtDlpProgress>();
  }

  /// Hoàn tất với đường dẫn file cuối cùng.
  Future<String> get result async {
    await _process.done;
    final path = _filePath;
    if (path == null) throw const ProcessException('Không xác định được file đầu ra');
    return path;
  }

  void cancel() => _process.cancel();
}

/// Tham số chọn định dạng video MP4 tương thích rộng (H.264 + AAC).
/// [maxHeight] `null` = chất lượng cao nhất.
List<String> mp4FormatArgs(int? maxHeight) => [
  '-f',
  'bv*+ba/b',
  '-S',
  [if (maxHeight != null) 'res:$maxHeight', 'vcodec:h264', 'acodec:aac', 'ext:mp4:m4a'].join(','),
  '--merge-output-format',
  'mp4',
];
