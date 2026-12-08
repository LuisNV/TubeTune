import '../../../../core/presentation/safe_cubit.dart';
import '../../domain/entities/audio_quality.dart';

part 'download_options_state.dart';

class DownloadOptionsCubit extends SafeCubit<DownloadOptionsState> {
  DownloadOptionsCubit({int bitrateKbps = 320, bool embedMetadata = true})
    : super(
        DownloadOptionsState(
          quality: AudioQuality.of(bitrateKbps),
          videoQuality: VideoQuality.of(720),
          embedMetadata: embedMetadata,
        ),
      );

  void selectFormat(MediaFormat f) => safeEmit(state.copyWith(format: f));
  void selectQuality(AudioQuality q) => safeEmit(state.copyWith(quality: q));
  void selectVideoQuality(VideoQuality q) => safeEmit(state.copyWith(videoQuality: q));
  void setEmbedMetadata(bool v) => safeEmit(state.copyWith(embedMetadata: v));

  /// Người dùng gõ tên file (TextField đã giữ chữ, không cần đồng bộ lại).
  void editFileName(String v) => safeEmit(state.copyWith(fileName: v));

  /// Đặt tên file mặc định (vd. từ tiêu đề video).
  void resetFileName(String v) =>
      safeEmit(state.copyWith(fileName: v, fileNameVersion: state.fileNameVersion + 1));

  /// Áp dụng giá trị mặc định từ cài đặt.
  void applyDefaults({required int bitrateKbps, required bool embedMetadata}) =>
      safeEmit(state.copyWith(quality: AudioQuality.of(bitrateKbps), embedMetadata: embedMetadata));
}
