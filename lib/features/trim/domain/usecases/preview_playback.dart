import '../repositories/trim_repository.dart';

/// Gom các thao tác nghe thử thành một use case cho ViewModel.
class PreviewPlayback {
  const PreviewPlayback(this._player);
  final AudioPreviewRepository _player;

  Stream<int> get positionMs => _player.positionMs;
  Stream<bool> get playing => _player.playing;

  Future<void> play(String path, int from, int to) =>
      _player.play(path, fromSeconds: from, toSeconds: to);
  Future<void> updateRange(int from, int to) => _player.updateRange(fromSeconds: from, toSeconds: to);
  Future<void> pause() => _player.pause();
  Future<void> dispose() => _player.dispose();
}
