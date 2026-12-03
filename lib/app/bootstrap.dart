import 'dart:async';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../core/process/process_runner.dart';
import '../core/usecase/usecase.dart';
import '../features/download/domain/usecases/watch_completed_downloads.dart';
import '../features/history/domain/entities/history_entry.dart';
import '../features/history/domain/usecases/history_usecases.dart';
import '../features/settings/domain/usecases/get_settings.dart';
import '../features/tools/presentation/viewmodels/tools_view_model.dart';
import '../features/trim/domain/repositories/trim_repository.dart';
import 'di.dart';

/// Khởi tạo và nối các feature với nhau (không feature nào import feature kia).
Future<void> bootstrap() async {
  // yt-dlp/ffmpeg do app tự tải nằm ở <Application Support>/bin.
  try {
    final support = await getApplicationSupportDirectory();
    final bin = Directory(p.join(support.path, 'bin'));
    await bin.create(recursive: true);
    ProcessRunner.managedBinDir = bin.path;
  } catch (_) {
    // Không có thư mục riêng thì vẫn dùng công cụ trong máy.
  }

  await configureDependencies();
  await sl<GetSettings>()(const NoParams());

  // Thiếu công cụ thì tự tải nền, thanh báo ở màn hình chính hiện tiến độ.
  unawaited(sl<ToolsViewModel>().ensureInstalled());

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
