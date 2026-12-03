/// Biên độ đã chuẩn hoá (0..1) cho từng cột của waveform.
class Waveform {
  const Waveform(this.peaks, {required this.durationSeconds});
  final List<double> peaks;
  final int durationSeconds;

  static Waveform placeholder(int bars, int durationSeconds) => Waveform(
        List.filled(bars, 0.15),
        durationSeconds: durationSeconds,
      );
}
