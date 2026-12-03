import 'package:flutter_test/flutter_test.dart';
import 'package:tubetune/core/process/ffmpeg_client.dart';
import 'package:tubetune/core/process/yt_dlp_client.dart';
import 'package:tubetune/core/utils/file_name.dart';
import 'package:tubetune/core/utils/time_format.dart';
import 'package:tubetune/features/trim/domain/entities/trim_selection.dart';
import 'package:tubetune/features/video_info/domain/usecases/fetch_video_info.dart';

void main() {
  group('core utils', () {
    test('formatSeconds', () {
      expect(formatSeconds(0), '0:00');
      expect(formatSeconds(105), '1:45');
      expect(formatSeconds(3725), '1:02:05');
    });

    test('sanitizeFileName loại ký tự không hợp lệ', () {
      expect(sanitizeFileName('a/b:c?.mp3'), 'a_b_c_.mp3');
      expect(sanitizeFileName('   '), 'audio');
      expect(stripExtension('Bài hát.mp3'), 'Bài hát');
      expect(stripExtension('v1.2 live'), 'v1.2 live');
    });
  });

  group('TrimSelection', () {
    test('giữ start < end và trong khoảng', () {
      final s = TrimSelection.full(240).withStart(45).withEnd(105);
      expect(s.length, 60);
      expect(s.withStart(200).start, 104);
      expect(s.withEnd(10).end, 46);
      expect(s.withStart(-5).start, 0);
      expect(s.withEnd(999).end, 240);
      expect(s.reset().length, 240);
    });
  });

  test('nhận diện link YouTube', () {
    expect(FetchVideoInfo.isYoutubeUrl('https://www.youtube.com/watch?v=abc'), isTrue);
    expect(FetchVideoInfo.isYoutubeUrl('youtu.be/abc'), isTrue);
    expect(FetchVideoInfo.isYoutubeUrl('https://music.youtube.com/playlist?list=x'), isTrue);
    expect(FetchVideoInfo.isYoutubeUrl('https://vimeo.com/1'), isFalse);
  });

  test('nhận diện lỗi xác nhận bot của YouTube', () {
    expect(
      YtDlpClient.isBotCheck(
        "[youtube] bq6CqXpfwuM: Sign in to confirm you’re not a bot. This helps protect our community.",
      ),
      isTrue,
    );
    expect(YtDlpClient.isBotCheck('Private video'), isFalse);
  });

  test('nhận diện lỗi không đọc được cookies', () {
    const msg =
        'could not find chrome cookies database in "/Users/x/Library/Application Support/Google/Chrome"';
    expect(YtDlpClient.isCookieError(msg), isTrue);
    expect(YtDlpClient.friendlyError(msg), YtDlpClient.cookieHint);
  });

  test('parseTimecode', () {
    expect(parseTimecode('45'), 45);
    expect(parseTimecode('1:05'), 65);
    expect(parseTimecode('01:02:05'), 3725);
    expect(parseTimecode('1:75'), isNull);
    expect(parseTimecode('abc'), isNull);
    expect(parseTimecode(''), isNull);
  });

  test('TrimSelection kéo cả khung giữ độ dài', () {
    final s = TrimSelection.full(240).withStart(45).withEnd(85);
    final moved = s.moveTo(100);
    expect([moved.start, moved.end], [100, 140]);
    final atEnd = s.moveTo(230);
    expect([atEnd.start, atEnd.end], [200, 240]);
    final ring = TrimSelection.full(240).withStart(220).withLength(40);
    expect([ring.start, ring.end], [200, 240]);
  });

  test('clipArgs cho MP4 có fade hình và tiếng', () {
    final args = clipArgs(
      input: 'in.mp4',
      output: 'out.mp4',
      start: 10,
      end: 40,
      container: ClipContainer.mp4,
      fadeIn: true,
      fadeOut: true,
    );
    expect(args, containsAllInOrder(['-ss', '10', '-to', '40', '-i', 'in.mp4']));
    expect(args, contains('fade=t=in:st=0:d=2,fade=t=out:st=28:d=2'));
    expect(args, contains('afade=t=in:st=0:d=2,afade=t=out:st=28:d=2'));
    expect(args, contains('libx264'));
    expect(args, isNot(contains('-vn')));
    expect(args.last, 'out.mp4');
  });
}
