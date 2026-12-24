import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/time_format.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/labeled_checkbox.dart';
import '../../../../core/widgets/message_listener.dart';
import '../../../../core/widgets/page_scaffold.dart';
import '../../../../core/widgets/section_label.dart';
import '../../../../core/widgets/select_chip.dart';
import '../../domain/entities/export_request.dart';
import '../bloc/trim_bloc.dart';
import '../widgets/export_panel.dart';
import '../widgets/time_stepper.dart';
import '../widgets/waveform_selector.dart';

/// Màn hình "Cắt đoạn". Trả về [TrimOutcome] khi chọn "Thêm vào hàng đợi".
class TrimPage extends StatefulWidget {
  const TrimPage({super.key});

  @override
  State<TrimPage> createState() => _TrimPageState();
}

class _TrimPageState extends State<TrimPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<TrimBloc>().add(const TrimStarted()));
  }

  void _addToQueue() => context.read<TrimBloc>().add(const TrimQueueRequested());

  @override
  Widget build(BuildContext context) {
    final source = context.read<TrimBloc>().state.source;

    // Bloc báo kết quả "Thêm vào hàng đợi" qua state.outcome: đóng màn hình, trả kết quả về.
    return BlocListener<TrimBloc, TrimState>(
      listenWhen: (a, b) => b.outcome != null && !identical(a.outcome, b.outcome),
      listener: (context, s) => Navigator.of(context).pop<TrimOutcome>(s.outcome),
      child: MessageListener<TrimBloc, TrimState>(
        select: (s) => s.message,
        child: PageScaffold(
          children: [
            _Header(title: source.title, channel: source.channel),
            TwoPane(
              breakpoint: 980,
              main: const _EditorCard(),
              side: ExportPanel(onAddToQueue: _addToQueue),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.title, required this.channel});
  final String title;
  final String channel;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Tooltip(
          message: 'Quay lại',
          child: SizedBox.square(
            dimension: 44,
            child: OutlinedButton(
              onPressed: () => Navigator.of(context).maybePop(),
              style: OutlinedButton.styleFrom(
                padding: EdgeInsets.zero,
                side: const BorderSide(color: AppColors.border),
              ),
              child: const Icon(Icons.chevron_left, size: 22),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Cắt đoạn', style: AppTheme.display(size: 22, weight: FontWeight.w700)),
              Text(
                [title, if (channel.isNotEmpty) channel].join(' · '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _EditorCard extends StatelessWidget {
  const _EditorCard();

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<TrimBloc>();
    final st = context.watch<TrimBloc>().state;
    const tabular = [FontFeature.tabularFigures()];

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Tooltip(
                message: 'Phát / tạm dừng',
                child: SizedBox.square(
                  dimension: 52,
                  child: IconButton.filled(
                    onPressed: st.isReady ? () => bloc.add(const TrimPlayToggled()) : null,
                    style: IconButton.styleFrom(backgroundColor: AppColors.accent),
                    icon: Icon(
                      st.playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Nghe thử đoạn đã chọn',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                    Text(
                      '${st.startLabel} → ${st.endLabel} · tổng ${st.totalLabel}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                        fontFeatures: tabular,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          _status(st, bloc),
          WaveformSelector(
            waveform: st.waveform,
            selection: st.selection,
            playhead: st.playheadFraction,
            onStartChanged: (f) => bloc.add(TrimStartDragged(f)),
            onEndChanged: (f) => bloc.add(TrimEndDragged(f)),
            onMoved: (f) => bloc.add(TrimWindowMoved(f)),
            fixedWindow: st.isFixedWindow,
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final l in st.axisLabels)
                Text(
                  l,
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontFeatures: tabular),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(
                st.isFixedWindow ? Icons.swipe_rounded : Icons.open_with_rounded,
                size: 15,
                color: AppColors.textHint,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  st.dragHint,
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
              ),
            ],
          ),
          if (st.chapters.isNotEmpty) ...[
            const SizedBox(height: 16),
            const SectionLabel('Phân cảnh', size: 13),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (i, c) in st.chapters.indexed)
                  SelectChip(
                    label: '${formatSeconds(c.start)} · ${c.title}',
                    selected: st.selectedChapter == i,
                    onTap: () => bloc.add(TrimChapterSelected(i)),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 18),
          LayoutBuilder(
            builder: (context, c) {
              final items = [
                TimeStepper(
                  label: 'Bắt đầu',
                  value: st.startLabel,
                  onMinus: () => bloc.add(const TrimStartNudged(-1)),
                  onPlus: () => bloc.add(const TrimStartNudged(1)),
                  onSubmitted: (text) {
                    final error = st.checkStartText(text);
                    if (error == null) bloc.add(TrimStartTyped(text));
                    return error;
                  },
                  minusTooltip: 'Lùi điểm bắt đầu 1 giây',
                  plusTooltip: 'Tiến điểm bắt đầu 1 giây',
                ),
                TimeStepper(
                  label: 'Kết thúc',
                  value: st.endLabel,
                  onMinus: () => bloc.add(const TrimEndNudged(-1)),
                  onPlus: () => bloc.add(const TrimEndNudged(1)),
                  onSubmitted: (text) {
                    final error = st.checkEndText(text);
                    if (error == null) bloc.add(TrimEndTyped(text));
                    return error;
                  },
                  minusTooltip: 'Lùi điểm kết thúc 1 giây',
                  plusTooltip: 'Tiến điểm kết thúc 1 giây',
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Độ dài đoạn cắt',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.track,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(st.lengthLabel, style: AppTheme.display(size: 18, weight: FontWeight.w700)),
                    ),
                  ],
                ),
              ];
              if (c.maxWidth < 560) {
                return Column(
                  children: [
                    for (final i in items) ...[i, const SizedBox(height: 12)],
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < items.length; i++) ...[
                    if (i > 0) const SizedBox(width: 12),
                    Expanded(child: items[i]),
                  ],
                ],
              );
            },
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 20,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              LabeledCheckbox(
                value: st.selection.fadeIn,
                label: 'Fade in 2 giây',
                onChanged: (v) => bloc.add(TrimFadeInChanged(v)),
              ),
              LabeledCheckbox(
                value: st.selection.fadeOut,
                label: 'Fade out 2 giây',
                onChanged: (v) => bloc.add(TrimFadeOutChanged(v)),
              ),
              TextButton(
                onPressed: () => bloc.add(const TrimSelectionReset()),
                style: TextButton.styleFrom(minimumSize: const Size(0, 44)),
                child: const Text('Chọn lại toàn bộ', style: TextStyle(fontSize: 14)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _status(TrimState st, TrimBloc bloc) {
    switch (st.phase) {
      case TrimPhase.preparing:
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Đang tải audio để nghe thử… ${(st.prepareProgress * 100).round()}%',
                style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 6),
              LinearProgressIndicator(
                value: st.prepareProgress == 0 ? null : st.prepareProgress,
                minHeight: 4,
                backgroundColor: AppColors.track,
                color: AppColors.accent,
              ),
            ],
          ),
        );
      case TrimPhase.error:
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.dangerBg,
            border: Border.all(color: AppColors.dangerBorder),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              const Icon(Icons.error_outline, color: AppColors.accentDark, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Không tải được audio: ${st.error ?? ''}\nBạn vẫn có thể chọn đoạn và thêm vào hàng đợi.',
                  style: const TextStyle(fontSize: 13, color: AppColors.danger),
                ),
              ),
              TextButton(onPressed: () => bloc.add(const TrimStarted()), child: const Text('Thử lại')),
            ],
          ),
        );
      case TrimPhase.ready:
        return const SizedBox.shrink();
    }
  }
}
