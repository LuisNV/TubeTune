import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/time_format.dart';

class VideoThumbnail extends StatelessWidget {
  const VideoThumbnail({super.key, this.url, this.durationSeconds, this.badge, this.loading = false});

  final String? url;
  final int? durationSeconds;
  final String? badge;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final label = badge ?? (durationSeconds != null ? formatSeconds(durationSeconds!) : null);
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 240,
        height: 135,
        color: AppColors.thumbnailBg,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (url != null)
              Image.network(url!, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox.shrink()),
            Center(
              child: loading
                  ? const CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5)
                  : url == null
                  ? const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 44)
                  : null,
            ),
            if (label != null)
              Positioned(
                right: 8,
                bottom: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: .75),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    label,
                    style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
