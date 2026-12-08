import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tubetune/core/utils/result.dart';
import 'package:tubetune/features/download/domain/entities/audio_quality.dart';
import 'package:tubetune/features/download/domain/entities/download_request.dart';
import 'package:tubetune/features/download/domain/entities/download_task.dart';
import 'package:tubetune/features/download/domain/repositories/download_repository.dart';
import 'package:tubetune/features/download/domain/usecases/enqueue_downloads.dart';
import 'package:tubetune/features/download/presentation/cubit/download_options_cubit.dart';
import 'package:tubetune/features/home/presentation/cubit/home_cubit.dart';
import 'package:tubetune/features/settings/domain/entities/app_settings.dart';
import 'package:tubetune/features/video_info/domain/entities/video_info.dart';
import 'package:tubetune/features/video_info/domain/repositories/video_info_repository.dart';
import 'package:tubetune/features/video_info/domain/usecases/fetch_video_info.dart';
import 'package:tubetune/features/video_info/presentation/cubit/video_info_cubit.dart';

const _url = 'https://www.youtube.com/watch?v=abc';
const _video = VideoInfo(id: 'abc', url: _url, title: 'Bài hát', channel: 'Kênh', durationSeconds: 200);

class _FakeVideoRepo implements VideoInfoRepository {
  @override
  Future<Result<VideoInfo>> fetch(String url) async => const Success(_video);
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

void main() {
  group('DownloadOptionsCubit', () {
    blocTest<DownloadOptionsCubit, DownloadOptionsState>(
      'chọn MP4 đổi nhãn nút tải',
      build: DownloadOptionsCubit.new,
      act: (c) => c.selectFormat(MediaFormat.mp4),
      verify: (c) {
        expect(c.state.isVideo, isTrue);
        expect(c.state.actionLabel, 'Tải MP4');
      },
    );

    blocTest<DownloadOptionsCubit, DownloadOptionsState>(
      'đặt lại tên file tăng fileNameVersion, gõ tên thì không',
      build: DownloadOptionsCubit.new,
      act: (c) => c
        ..resetFileName('A')
        ..editFileName('B'),
      expect: () => [
        isA<DownloadOptionsState>()
            .having((s) => s.fileName, 'fileName', 'A')
            .having((s) => s.fileNameVersion, 'version', 1),
        isA<DownloadOptionsState>()
            .having((s) => s.fileName, 'fileName', 'B')
            .having((s) => s.fileNameVersion, 'version', 1),
      ],
    );
  });

  group('VideoInfoCubit', () {
    blocTest<VideoInfoCubit, VideoInfoState>(
      'load: loading rồi loaded',
      build: () => VideoInfoCubit(FetchVideoInfo(_FakeVideoRepo())),
      act: (c) => c.load(_url),
      expect: () => [
        isA<VideoInfoState>().having((s) => s.status, 'status', VideoInfoStatus.loading),
        isA<VideoInfoState>()
            .having((s) => s.status, 'status', VideoInfoStatus.loaded)
            .having((s) => s.info?.title, 'title', 'Bài hát'),
      ],
    );

    blocTest<VideoInfoCubit, VideoInfoState>(
      'link không phải YouTube báo lỗi',
      build: () => VideoInfoCubit(FetchVideoInfo(_FakeVideoRepo())),
      act: (c) => c.load('https://example.com'),
      skip: 1,
      expect: () => [isA<VideoInfoState>().having((s) => s.status, 'status', VideoInfoStatus.error)],
    );
  });

  group('HomeCubit', () {
    late VideoInfoCubit video;
    late DownloadOptionsCubit options;
    late _FakeDownloadRepo downloads;

    setUp(() {
      video = VideoInfoCubit(FetchVideoInfo(_FakeVideoRepo()));
      options = DownloadOptionsCubit();
      downloads = _FakeDownloadRepo();
    });

    HomeCubit build() => HomeCubit(
      video: video,
      options: options,
      enqueue: EnqueueDownloads(downloads),
      settings: () => const AppSettings(saveDirectory: '/tmp/out', defaultBitrateKbps: 192),
    );

    test('áp dụng bitrate mặc định từ cài đặt', () {
      build();
      expect(options.state.quality.kbps, 192);
    });

    test('tải xong thông tin video thì điền tên file', () async {
      final home = build();
      await video.load(_url);
      await Future<void>.delayed(Duration.zero);
      expect(options.state.fileName, 'Bài hát');
      await home.close();
    });

    blocTest<HomeCubit, HomeState>(
      'submit đưa vào hàng đợi và báo thông báo',
      build: build,
      act: (c) {
        options.selectFormat(MediaFormat.mp4);
        c.onUrlChanged(_url);
        return c.submit();
      },
      expect: () => [
        isA<HomeState>().having((s) => s.submitting, 'submitting', true),
        isA<HomeState>().having((s) => s.message?.text, 'message', 'Đã thêm vào hàng đợi'),
        isA<HomeState>().having((s) => s.submitting, 'submitting', false),
      ],
      verify: (_) {
        expect(downloads.requests.single.format, MediaFormat.mp4);
        expect(downloads.requests.single.outputDirectory, '/tmp/out');
      },
    );
  });
}
