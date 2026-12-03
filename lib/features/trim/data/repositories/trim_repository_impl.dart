import 'dart:async';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/platform/file_launcher.dart';
import '../../../../core/process/yt_dlp_client.dart';
import '../../../../core/utils/result.dart';
import '../../domain/entities/export_format.dart';
import '../../domain/entities/export_request.dart';
import '../../domain/entities/prepared_audio.dart';
import '../../domain/entities/waveform.dart';
import '../../domain/repositories/trim_repository.dart';
import '../datasources/trim_audio_data_source.dart';

class TrimRepositoryImpl implements TrimRepository {
  TrimRepositoryImpl(this._source, this._launcher);

  final TrimAudioDataSource _source;
  final FileLauncher _launcher;
  final _exports = StreamController<ExportedClip>.broadcast();

  @override
  Future<Result<PreparedAudio>> prepare(String url, {ProgressListener? onProgress}) =>
      _guard(() => _source.prepare(url, onProgress));

  @override
  Future<Result<Waveform>> waveform(PreparedAudio audio, {int bars = 120}) =>
      _guard(() => _source.waveform(audio, bars));

  @override
  Future<Result<String>> export(ExportRequest request, {ProgressListener? onProgress}) async {
    final r = await _guard(() => _source.export(request, onProgress));
    final path = r.valueOrNull;
    if (path != null) {
      _exports.add(
        ExportedClip(
          path: path,
          title: request.title.isEmpty ? request.fileName : request.title,
          bitrateKbps: request.bitrateKbps,
          qualityLabel: request.format.isVideo
              ? 'MP4 · ${request.videoHeight == null ? 'tốt nhất' : '${request.videoHeight}p'}'
              : request.format == ExportFormat.ringtone
              ? 'Nhạc chuông'
              : '${request.bitrateKbps} kbps',
        ),
      );
    }
    return r;
  }

  @override
  Stream<ExportedClip> watchExports() => _exports.stream;

  @override
  Future<Result<Unit>> open(String path) async => await _launcher.openFile(path)
      ? const Success(unit)
      : const Error(StorageFailure('Không mở được file'));

  Future<Result<T>> _guard<T>(Future<T> Function() body) async {
    try {
      return Success(await body());
    } on ToolNotFoundException catch (e) {
      return Error(ToolNotFoundFailure(e.toString()));
    } on ProcessCancelledException {
      return const Error(CancelledFailure());
    } on ProcessException catch (e) {
      return Error(ProcessFailure(YtDlpClient.friendlyError(e.message)));
    } catch (e) {
      return Error(UnexpectedFailure(e.toString()));
    }
  }
}
