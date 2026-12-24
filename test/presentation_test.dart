import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tubetune/core/error/failures.dart';
import 'package:tubetune/core/utils/result.dart';
import 'package:tubetune/features/download/domain/entities/audio_quality.dart';
import 'package:tubetune/features/download/domain/entities/download_request.dart';
import 'package:tubetune/features/download/domain/entities/download_task.dart';
import 'package:tubetune/features/download/domain/repositories/download_repository.dart';
import 'package:tubetune/features/download/domain/usecases/enqueue_downloads.dart';
import 'package:tubetune/features/download/presentation/cubit/download_options_cubit.dart';
import 'package:tubetune/features/home/presentation/bloc/home_bloc.dart';
import 'package:tubetune/features/settings/domain/entities/app_settings.dart';
import 'package:tubetune/features/trim/domain/entities/export_format.dart';
import 'package:tubetune/features/trim/domain/entities/export_request.dart';
import 'package:tubetune/features/trim/domain/entities/prepared_audio.dart';
import 'package:tubetune/features/trim/domain/entities/trim_chapter.dart';
import 'package:tubetune/features/trim/domain/entities/trim_source.dart';
import 'package:tubetune/features/trim/domain/entities/waveform.dart';
import 'package:tubetune/features/trim/domain/repositories/trim_repository.dart';
import 'package:tubetune/features/trim/domain/usecases/export_clip.dart';
import 'package:tubetune/features/trim/domain/usecases/load_waveform.dart';
import 'package:tubetune/features/trim/domain/usecases/open_exported_file.dart';
import 'package:tubetune/features/trim/domain/usecases/prepare_trim_audio.dart';
import 'package:tubetune/features/trim/domain/usecases/preview_playback.dart';
import 'package:tubetune/features/trim/presentation/bloc/trim_bloc.dart';
import 'package:tubetune/features/video_info/data/models/video_info_model.dart';
import 'package:tubetune/features/video_info/domain/entities/video_chapter.dart';
import 'package:tubetune/features/video_info/domain/entities/video_info.dart';
import 'package:tubetune/features/video_info/domain/repositories/video_info_repository.dart';
import 'package:tubetune/features/video_info/domain/usecases/fetch_video_info.dart';
import 'package:tubetune/features/video_info/presentation/bloc/video_info_bloc.dart';

const _url = 'https://www.youtube.com/watch?v=abc';
const _url2 = 'https://www.youtube.com/watch?v=xyz';

const _chapterUrl = 'https://www.youtube.com/watch?v=chap';
const _chapters = [
  VideoChapter(title: 'Hết bánh bao rồi', startSeconds: 0, endSeconds: 141),
  VideoChapter(title: 'Làm ơn cho ít cay thôi', startSeconds: 141, endSeconds: 280),
  VideoChapter(title: 'Chỉ nhận tiền mặt', startSeconds: 280, endSeconds: 421),
];

VideoInfo _video(String url) {
  final id = url.split('v=').last;
  return VideoInfo(
    id: id,
    url: url,
    title: 'Bài $id',
    channel: 'Kênh',
    durationSeconds: 421,
    chapters: url == _chapterUrl ? _chapters : const [],
  );
}

/// Trả kết quả sau [delay]; đếm số lần được gọi.
class _FakeVideoRepo implements VideoInfoRepository {
  _FakeVideoRepo({this.delay = Duration.zero});
  final Duration delay;
  final calls = <String>[];

  @override
  Future<Result<VideoInfo>> fetch(String url) async {
    calls.add(url);
    await Future<void>.delayed(delay);
    return Success(_video(url));
  }
}

class _FakeDownloadRepo implements DownloadRepository {
  final requests = <DownloadRequest>[];

  @override
  List<String> enqueue(List<DownloadRequest> r) {
    requests.addAll(r);
    return [for (var i = 0; i < r.length; i++) 'id$i'];
  }

  @override
  List<DownloadTask> get tasks => const [];
  @override
  Stream<List<DownloadTask>> watchQueue() => const Stream.empty();
  @override
  Stream<DownloadTask> watchCompleted() => const Stream.empty();
  @override
  void cancel(String id) {}
  @override
  void retry(String id) {}
  @override
  void remove(String id) {}
  @override
  void clearFinished() {}
  @override
  Future<Result<Unit>> open(String path) async => const Success(unit);
  @override
  Future<Result<Unit>> reveal(String path) async => const Success(unit);
}

class _FakeTrimRepo implements TrimRepository {
  ExportRequest? exported;

  @override
  Future<Result<PreparedAudio>> prepare(String url, {ProgressListener? onProgress}) async {
    onProgress?.call(1);
    return const Success(PreparedAudio(path: '/tmp/a.m4a', durationSeconds: 100));
  }

  @override
  Future<Result<Waveform>> waveform(PreparedAudio audio, {int bars = 120}) async =>
      Success(Waveform(List.filled(bars, .5), durationSeconds: audio.durationSeconds));

  @override
  Future<Result<String>> export(ExportRequest request, {ProgressListener? onProgress}) async {
    exported = request;
    onProgress?.call(1);
    return Success('${request.outputDirectory}/${request.fileName}.${request.format.extension}');
  }

  @override
  Stream<ExportedClip> watchExports() => const Stream.empty();
  @override
  Future<Result<Unit>> open(String path) async => const Error(StorageFailure('Không mở được'));
}

class _FakePlayer implements AudioPreviewRepository {
  final _playing = StreamController<bool>.broadcast();
  final played = <(int, int)>[];

  @override
  Stream<int> get positionMs => const Stream.empty();
  @override
  Stream<bool> get playing => _playing.stream;
  @override
  Future<void> play(String path, {required int fromSeconds, required int toSeconds}) async {
    played.add((fromSeconds, toSeconds));
    _playing.add(true);
  }

  @override
  Future<void> updateRange({required int fromSeconds, required int toSeconds}) async {}
  @override
  Future<void> pause() async => _playing.add(false);
  @override
  Future<void> dispose() => _playing.close();
}

void main() {
  // ------------------------------------------------------------ Cubit
  group('DownloadOptionsCubit', () {
    blocTest<DownloadOptionsCubit, DownloadOptionsState>(
      'chọn MP4 đổi nhãn nút tải',
      build: DownloadOptionsCubit.new,
      act: (c) => c.selectFormat(MediaFormat.mp4),
      verify: (c) => expect(c.state.actionLabel, 'Tải MP4'),
    );

    blocTest<DownloadOptionsCubit, DownloadOptionsState>(
      'đặt lại tên file tăng fileNameVersion, gõ tên thì không',
      build: DownloadOptionsCubit.new,
      act: (c) => c
        ..resetFileName('A')
        ..editFileName('B'),
      verify: (c) {
        expect(c.state.fileName, 'B');
        expect(c.state.fileNameVersion, 1);
      },
    );
  });

  // ------------------------------------------------------------ VideoInfoBloc
  group('VideoInfoBloc', () {
    blocTest<VideoInfoBloc, VideoInfoState>(
      'VideoInfoRequested: loading rồi loaded',
      build: () => VideoInfoBloc(FetchVideoInfo(_FakeVideoRepo())),
      act: (b) => b.add(const VideoInfoRequested(_url)),
      expect: () => [
        isA<VideoInfoState>().having((s) => s.status, 'status', VideoInfoStatus.loading),
        isA<VideoInfoState>()
            .having((s) => s.status, 'status', VideoInfoStatus.loaded)
            .having((s) => s.info?.url, 'url', _url),
      ],
    );

    blocTest<VideoInfoBloc, VideoInfoState>(
      'restartable: yêu cầu mới huỷ kết quả của yêu cầu cũ',
      build: () => VideoInfoBloc(FetchVideoInfo(_FakeVideoRepo(delay: const Duration(milliseconds: 50)))),
      act: (b) => b
        ..add(const VideoInfoRequested(_url))
        ..add(const VideoInfoRequested(_url2)),
      wait: const Duration(milliseconds: 150),
      verify: (b) {
        expect(b.state.status, VideoInfoStatus.loaded);
        expect(b.state.info?.url, _url2);
      },
    );

    blocTest<VideoInfoBloc, VideoInfoState>(
      'đổi link khi đang tải: bỏ kết quả của link cũ',
      build: () => VideoInfoBloc(FetchVideoInfo(_FakeVideoRepo(delay: const Duration(milliseconds: 50)))),
      act: (b) async {
        b.add(const VideoInfoRequested(_url));
        await Future<void>.delayed(const Duration(milliseconds: 10));
        b.add(const VideoUrlChanged('https://www.youtube.com/watch?v=new'));
      },
      wait: const Duration(milliseconds: 100),
      verify: (b) {
        expect(b.state.status, VideoInfoStatus.idle);
        expect(b.state.info, isNull);
      },
    );

    blocTest<VideoInfoBloc, VideoInfoState>(
      'link không phải YouTube báo lỗi',
      build: () => VideoInfoBloc(FetchVideoInfo(_FakeVideoRepo())),
      act: (b) => b.add(const VideoInfoRequested('https://example.com')),
      skip: 1,
      expect: () => [isA<VideoInfoState>().having((s) => s.status, 'status', VideoInfoStatus.error)],
    );
  });

  // ------------------------------------------------------------ HomeBloc
  group('HomeBloc', () {
    late _FakeVideoRepo videoRepo;
    late VideoInfoBloc video;
    late DownloadOptionsCubit options;
    late _FakeDownloadRepo downloads;

    setUp(() {
      videoRepo = _FakeVideoRepo();
      video = VideoInfoBloc(FetchVideoInfo(videoRepo));
      options = DownloadOptionsCubit();
      downloads = _FakeDownloadRepo();
    });

    HomeBloc build() => HomeBloc(
      video: video,
      options: options,
      enqueue: EnqueueDownloads(downloads),
      settings: () => const AppSettings(saveDirectory: '/tmp/out', defaultBitrateKbps: 192),
    );

    test('áp dụng bitrate mặc định từ cài đặt', () {
      build();
      expect(options.state.quality.kbps, 192);
    });

    blocTest<HomeBloc, HomeState>(
      'gõ link: chỉ tải xem trước một lần sau khi ngừng gõ (debounce)',
      build: build,
      act: (b) async {
        for (final u in ['https://www.youtube.com/watch?v=a', 'https://www.youtube.com/watch?v=ab', _url]) {
          b.add(HomeUrlChanged(u));
          await Future<void>.delayed(const Duration(milliseconds: 100));
        }
      },
      wait: HomeBloc.debounce + const Duration(milliseconds: 100),
      verify: (_) {
        expect(videoRepo.calls, [_url]);
        expect(options.state.fileName, _video(_url).title);
      },
    );

    blocTest<HomeBloc, HomeState>(
      'dán link: tải ngay và huỷ lượt chờ của lần gõ trước',
      build: build,
      act: (b) async {
        b.add(const HomeUrlChanged(_url));
        await Future<void>.delayed(const Duration(milliseconds: 100));
        b.add(const HomeUrlPasted(_url2));
      },
      wait: HomeBloc.debounce + const Duration(milliseconds: 100),
      verify: (_) => expect(videoRepo.calls, [_url2]),
    );

    blocTest<HomeBloc, HomeState>(
      'Tải: thêm vào hàng đợi, bấm lần hai khi đang xử lý bị bỏ (droppable)',
      build: build,
      act: (b) {
        options.selectFormat(MediaFormat.mp4);
        b
          ..add(const HomeUrlPasted(_url))
          ..add(const HomeSubmitted())
          ..add(const HomeSubmitted());
      },
      wait: const Duration(milliseconds: 50),
      verify: (b) {
        expect(b.state.submitting, isFalse);
        expect(b.state.message?.text, 'Đã thêm vào hàng đợi');
        expect(downloads.requests, hasLength(1));
        expect(downloads.requests.single.format, MediaFormat.mp4);
        expect(downloads.requests.single.outputDirectory, '/tmp/out');
      },
    );

    blocTest<HomeBloc, HomeState>(
      'Cắt đoạn: phát yêu cầu mở màn hình kèm TrimSource',
      build: build,
      act: (b) => b
        ..add(const HomeUrlPasted(_url))
        ..add(const HomeTrimRequested()),
      wait: const Duration(milliseconds: 50),
      verify: (b) {
        final source = b.state.trimNavigation?.source;
        expect(source?.url, _url);
        expect(source?.saveDirectory, '/tmp/out');
      },
    );
  });

  // ------------------------------------------------------------ TrimBloc
  group('TrimBloc', () {
    late _FakeTrimRepo repo;
    late _FakePlayer player;

    setUp(() {
      repo = _FakeTrimRepo();
      player = _FakePlayer();
    });

    TrimBloc build() => TrimBloc(
      source: const TrimSource(
        url: _url,
        title: 'Bài',
        channel: 'Kênh',
        suggestedFileName: 'Bài',
        saveDirectory: '/tmp/out',
        durationSeconds: 100,
      ),
      prepare: PrepareTrimAudio(repo),
      loadWaveform: LoadWaveform(repo),
      exportClip: ExportClip(repo),
      playback: PreviewPlayback(player),
      openFile: OpenExportedFile(repo),
      pickDirectory: (_) async => '/tmp/khac',
    );

    blocTest<TrimBloc, TrimState>(
      'TrimStarted: tải audio xong thì sẵn sàng',
      build: build,
      act: (b) => b.add(const TrimStarted()),
      verify: (b) {
        expect(b.state.phase, TrimPhase.ready);
        expect(b.state.isReady, isTrue);
      },
    );

    blocTest<TrimBloc, TrimState>(
      'nhạc chuông: khung cố định 40 giây, gõ giờ bắt đầu thì dời cả khung',
      build: build,
      act: (b) => b
        ..add(const TrimFormatChanged(ExportFormat.ringtone))
        ..add(const TrimStartTyped('0:30')),
      verify: (b) {
        expect(b.state.selection.length, 40);
        expect(b.state.selection.start, 30);
        expect(b.state.selection.end, 70);
      },
    );

    test('kiểm tra chữ gõ ở ô thời gian', () {
      final s = build().state; // khoảng chọn mặc định 19 → 45
      expect(s.checkStartText('abc'), isNotNull);
      expect(s.checkStartText('2:00'), contains('Vượt quá'));
      expect(s.checkEndText('0:10'), contains('phải sau'));
      expect(s.checkStartText('0:05'), isNull);
    });

    blocTest<TrimBloc, TrimState>(
      'xuất ngay: gọi repository và báo đường dẫn',
      build: build,
      act: (b) async {
        b.add(const TrimStarted());
        await Future<void>.delayed(Duration.zero);
        b.add(const TrimExportRequested());
      },
      wait: const Duration(milliseconds: 50),
      verify: (b) {
        expect(repo.exported?.selection, b.state.selection);
        expect(b.state.lastExportPath, '/tmp/out/Bài (cắt).mp3');
        expect(b.state.message?.text, startsWith('Đã lưu'));
      },
    );

    blocTest<TrimBloc, TrimState>(
      'Thêm vào hàng đợi: phát outcome cho màn hình đóng lại',
      build: build,
      act: (b) => b
        ..add(const TrimDirectoryChangeRequested())
        ..add(const TrimQueueRequested()),
      wait: const Duration(milliseconds: 20),
      verify: (b) {
        expect(b.state.outcome, isNotNull);
        expect(b.state.saveDirectory, '/tmp/khac');
      },
    );
  });

  // ------------------------------------------------------------ Phân cảnh
  group('Phân cảnh', () {
    test('đọc chapters của yt-dlp (giây lẻ, thiếu end_time)', () {
      final list = VideoInfoModel.chapters([
        {'start_time': 0.0, 'end_time': 141.4, 'title': 'Hết bánh bao rồi'},
        {'start_time': 141.4, 'title': ''},
        {'start_time': 280.0, 'end_time': 421.0, 'title': 'Chỉ nhận tiền mặt'},
      ], 421);
      expect(list.map((c) => (c.startSeconds, c.endSeconds)), [(0, 141), (141, 421), (280, 421)]);
      expect(list[1].title, 'Phân cảnh 2');
      expect(VideoInfoModel.chapters(null, 100), isEmpty);
    });

    test('tên file phân cảnh có số thứ tự', () {
      expect(HomeBloc.chapterFileName(2, 15, _chapters[2]), '03 - Chỉ nhận tiền mặt');
    });

    late VideoInfoBloc video;
    late DownloadOptionsCubit options;
    late _FakeDownloadRepo downloads;

    setUp(() {
      video = VideoInfoBloc(FetchVideoInfo(_FakeVideoRepo()));
      options = DownloadOptionsCubit();
      downloads = _FakeDownloadRepo();
    });

    HomeBloc build() => HomeBloc(
      video: video,
      options: options,
      enqueue: EnqueueDownloads(downloads),
      settings: () => const AppSettings(saveDirectory: '/tmp/out'),
    );

    blocTest<HomeBloc, HomeState>(
      'tải xong video có phân cảnh thì tick sẵn tất cả; bỏ một rồi tải',
      build: build,
      act: (b) async {
        b.add(const HomeUrlPasted(_chapterUrl));
        await Future<void>.delayed(const Duration(milliseconds: 20));
        b
          ..add(const HomeChapterToggled(1))
          ..add(const HomeChaptersSubmitted());
      },
      wait: const Duration(milliseconds: 50),
      verify: (b) {
        expect(b.state.selectedChapters, {0, 2});
        final r = downloads.requests;
        expect(r.map((e) => e.fileName), ['01 - Hết bánh bao rồi', '03 - Chỉ nhận tiền mặt']);
        expect(r.map((e) => (e.clip?.startSeconds, e.clip?.endSeconds)), [(0, 141), (280, 421)]);
        expect(r.every((e) => e.outputDirectory == '/tmp/out/Bài chap'), isTrue);
        expect(b.state.message?.text, contains('2 phân cảnh'));
      },
    );

    blocTest<HomeBloc, HomeState>(
      'Cắt một phân cảnh: TrimSource mang danh sách phân cảnh và phân cảnh chọn sẵn',
      build: build,
      act: (b) => b
        ..add(const HomeUrlPasted(_chapterUrl))
        ..add(const HomeTrimRequested(chapter: 1)),
      wait: const Duration(milliseconds: 50),
      verify: (b) {
        final source = b.state.trimNavigation!.source;
        expect(source.chapters, hasLength(3));
        expect(source.initialChapter, 1);
      },
    );

    test('TrimBloc: mở với phân cảnh chọn sẵn, bấm phân cảnh khác thì chọn đúng đoạn', () async {
      final repo = _FakeTrimRepo();
      final bloc = TrimBloc(
        source: const TrimSource(
          url: _chapterUrl,
          title: 'Bài',
          channel: 'Kênh',
          suggestedFileName: 'Bài',
          saveDirectory: '/tmp/out',
          durationSeconds: 421,
          chapters: [
            TrimChapter(title: 'A', start: 0, end: 141),
            TrimChapter(title: 'B', start: 141, end: 280),
          ],
          initialChapter: 1,
        ),
        prepare: PrepareTrimAudio(repo),
        loadWaveform: LoadWaveform(repo),
        exportClip: ExportClip(repo),
        playback: PreviewPlayback(_FakePlayer()),
        openFile: OpenExportedFile(repo),
        pickDirectory: (_) async => null,
      );
      expect((bloc.state.selection.start, bloc.state.selection.end), (141, 280));
      expect(bloc.state.selectedChapter, 1);
      bloc.add(const TrimChapterSelected(0));
      await Future<void>.delayed(Duration.zero);
      expect((bloc.state.selection.start, bloc.state.selection.end), (0, 141));
      await bloc.close();
    });
  });
}
