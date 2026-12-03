import '../core/usecase/usecase.dart';
import '../features/download/domain/usecases/watch_completed_downloads.dart';
import '../features/history/domain/entities/history_entry.dart';
import '../features/history/domain/usecases/history_usecases.dart';
import '../features/settings/domain/usecases/get_settings.dart';
import '../features/trim/domain/repositories/trim_repository.dart';
import 'di.dart';

/// Khởi tạo và nối các feature với nhau (không feature nào import feature kia).
Future<void> bootstrap() async {
  await configureDependencies();
  await sl<GetSettings>()(const NoParams());

  final addHistory = sl<AddHistoryEntry>();

  // download → history
  sl<WatchCompletedDownloads>()(const NoParams()).listen((task) {
    final path = task.outputPath;
    if (path == null) return;
    addHistory(
      HistoryEntry(
        id: task.id,
        title: task.request.title,
        filePath: path,
        bitrateKbps: task.request.bitrateKbps,
        createdAt: DateTime.now(),
        sourceUrl: task.request.url,
        isClip: task.request.clip != null,
        qualityLabel: task.request.qualityLabel,
        isVideo: task.request.isVideo,
      ),
    );
  });

  // trim (xuất ngay) → history
  sl<TrimRepository>().watchExports().listen((clip) {
    addHistory(
      HistoryEntry(
        id: 'clip-${DateTime.now().microsecondsSinceEpoch}',
        title: clip.title,
        filePath: clip.path,
        bitrateKbps: clip.bitrateKbps,
        createdAt: DateTime.now(),
        isClip: true,
        qualityLabel: clip.qualityLabel,
        isVideo: clip.path.toLowerCase().endsWith('.mp4'),
      ),
    );
  });
}
