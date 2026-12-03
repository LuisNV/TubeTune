import '../../../../core/utils/result.dart';
import '../entities/prepared_audio.dart';
import '../entities/waveform.dart';
import '../repositories/trim_repository.dart';

class LoadWaveform {
  const LoadWaveform(this._repo);
  final TrimRepository _repo;

  Future<Result<Waveform>> call(PreparedAudio audio, {int bars = 120}) =>
      _repo.waveform(audio, bars: bars);
}
