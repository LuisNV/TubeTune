import 'dart:async';

import 'package:audioplayers/audioplayers.dart';

import '../../domain/repositories/trim_repository.dart';

/// Phát thử bằng `audioplayers`, tự dừng khi tới điểm kết thúc.
class AudioPreviewDataSource implements AudioPreviewRepository {
  AudioPreviewDataSource() {
    _subs.add(
      _player.onPositionChanged.listen((pos) {
        _position.add(pos.inMilliseconds);
        if (_isPlaying && pos.inMilliseconds >= _toMs) {
          _player.pause();
          _player.seek(Duration(milliseconds: _fromMs));
        }
      }),
    );
    _subs.add(
      _player.onPlayerStateChanged.listen((s) {
        _isPlaying = s == PlayerState.playing;
        _playing.add(_isPlaying);
      }),
    );
  }

  final _player = AudioPlayer();
  final _position = StreamController<int>.broadcast();
  final _playing = StreamController<bool>.broadcast();
  final _subs = <StreamSubscription<dynamic>>[];

  String? _source;
  int _fromMs = 0;
  int _toMs = 0;
  bool _isPlaying = false;

  @override
  Stream<int> get positionMs => _position.stream;

  @override
  Stream<bool> get playing => _playing.stream;

  @override
  Future<void> play(String path, {required int fromSeconds, required int toSeconds}) async {
    _fromMs = fromSeconds * 1000;
    _toMs = toSeconds * 1000;
    if (_source != path) {
      _source = path;
      await _player.setSource(DeviceFileSource(path));
    }
    await _player.seek(Duration(milliseconds: _fromMs));
    await _player.resume();
  }

  @override
  Future<void> updateRange({required int fromSeconds, required int toSeconds}) async {
    _fromMs = fromSeconds * 1000;
    _toMs = toSeconds * 1000;
  }

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> dispose() async {
    for (final s in _subs) {
      await s.cancel();
    }
    await _player.dispose();
    await _position.close();
    await _playing.close();
  }
}
