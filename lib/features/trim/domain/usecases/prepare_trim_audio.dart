import '../../../../core/utils/result.dart';
import '../entities/prepared_audio.dart';
import '../repositories/trim_repository.dart';

class PrepareTrimAudio {
  const PrepareTrimAudio(this._repo);
  final TrimRepository _repo;

  Future<Result<PreparedAudio>> call(String url, {ProgressListener? onProgress}) =>
      _repo.prepare(url, onProgress: onProgress);
}
