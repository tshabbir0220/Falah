import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../shared/models/calendar_block.dart';
import '../../shared/models/checklist_item.dart';

class DayPickerHeader extends StatelessWidget {
  const DayPickerHeader({
    super.key,
    required this.day,
    required this.onPrev,
    required this.onNext,
    required this.onPick,
    required this.onToday,
  });

  final DateTime day;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final VoidCallback onPick;
  final VoidCallback onToday;

  bool get _isToday {
    final now = DateTime.now();
    return now.year == day.year && now.month == day.month && now.day == day.day;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final title = DateFormat('EEE, d MMM').format(day);

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Row(
        children: [
          IconButton.filledTonal(
            onPressed: onPrev,
            icon: const Icon(Icons.chevron_left),
            visualDensity: VisualDensity.compact,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: onPick,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                decoration: BoxDecoration(
                  color: cs.surfaceContainerHighest.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.6)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: Theme.of(context).textTheme.titleMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(Icons.calendar_today_outlined, size: 18, color: cs.onSurfaceVariant),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filledTonal(
            onPressed: onNext,
            icon: const Icon(Icons.chevron_right),
            visualDensity: VisualDensity.compact,
          ),
          const SizedBox(width: 8),
          if (!_isToday)
            TextButton(
              onPressed: onToday,
              child: const Text('Today'),
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: cs.primaryContainer.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: cs.primary.withValues(alpha: 0.2)),
              ),
              child: Text(
                'Today',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: cs.onPrimaryContainer,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
        ],
      ),
    );
  }
}

class TimelineGrid extends StatelessWidget {
  const TimelineGrid({
    super.key,
    required this.labelWidth,
    required this.minuteHeight,
  });

  final double labelWidth;
  final double minuteHeight;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final major = cs.outlineVariant.withValues(alpha: 0.28);
    final minor = cs.outlineVariant.withValues(alpha: 0.14);
    final labelStyle = Theme.of(context).textTheme.labelSmall?.copyWith(
          color: cs.onSurfaceVariant,
          fontFeatures: const [FontFeature.tabularFigures()],
        );

    return Column(
      children: List.generate(24, (h) {
        final showLabel = h % 2 == 0;
        return SizedBox(
          height: 60 * minuteHeight,
          child: Stack(
            children: [
              Positioned(
                top: 0,
                left: labelWidth,
                right: 0,
                child: Container(height: 1, color: major),
              ),
              Positioned(
                top: 30 * minuteHeight,
                left: labelWidth,
                right: 0,
                child: Container(height: 1, color: minor),
              ),
              Positioned(
                top: 2,
                left: 10,
                child: Opacity(
                  opacity: showLabel ? 1 : 0,
                  child: Text(
                    '${h.toString().padLeft(2, '0')}:00',
                    style: labelStyle,
                  ),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}

class NowIndicator extends StatelessWidget {
  const NowIndicator({
    super.key,
    required this.day,
    required this.minuteHeight,
    required this.leftInset,
  });

  final DateTime day;
  final double minuteHeight;
  final double leftInset;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final sameDay = now.year == day.year && now.month == day.month && now.day == day.day;
    if (!sameDay) return const SizedBox.shrink();

    final cs = Theme.of(context).colorScheme;
    final y = (now.hour * 60 + now.minute) * minuteHeight;
    final color = cs.tertiary;

    return Positioned(
      top: y,
      left: leftInset,
      right: 0,
      child: IgnorePointer(
        child: Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(color: cs.surface, width: 2),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(child: Container(height: 2, color: color.withValues(alpha: 0.85))),
          ],
        ),
      ),
    );
  }
}

class TimelineBlockCard extends StatelessWidget {
  const TimelineBlockCard({
    super.key,
    required this.block,
    required this.items,
    required this.onTap,
  });

  final CalendarBlock block;
  final List<ChecklistItem> items;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final typeColor = block.type.color(context);

    final isPrayer = block.isLocked;
    final bg = isPrayer
        ? Color.alphaBlend(cs.primaryContainer.withValues(alpha: 0.22), cs.surface)
        : Color.alphaBlend(typeColor.withValues(alpha: 0.16), cs.surface);
    final border = isPrayer
        ? cs.primary.withValues(alpha: 0.45)
        : typeColor.withValues(alpha: 0.55);

    final titleStyle = Theme.of(context).textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: 0.1,
        );
    final metaStyle = Theme.of(context).textTheme.labelSmall?.copyWith(
          color: cs.onSurfaceVariant,
          fontFeatures: const [FontFeature.tabularFigures()],
        );

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxH = constraints.maxHeight;
        final tasks = _previewItems(items);

        // Extremely short blocks need a compact layout (prevents RenderFlex overflow).
        final compact = maxH < 64;

        // Title row + meta row + internal spacing (approx).
        const baseNeeded = 58.0;
        const taskLine = 18.0; // single-line preview
        const taskGap = 4.0;

        final canShowTypeBadge = !isPrayer && !compact && maxH >= 62;
        final canShowProtectedHint = isPrayer && !compact && maxH >= 76;

        int maxTaskLines() {
          if (isPrayer || tasks.isEmpty) return 0;
          if (maxH < 92) return 0;
          final available = maxH - baseNeeded - 10; // leave breathing room
          if (available <= taskLine) return 1;
          final lines = ((available + taskGap) / (taskLine + taskGap)).floor();
          return lines.clamp(1, 4);
        }

        final lines = maxTaskLines();

        final taskStyle = Theme.of(context).textTheme.bodySmall?.copyWith(
              height: 1.12,
              color: cs.onSurface,
            );

        return RepaintBoundary(
          child: Material(
            color: bg,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: border, width: isPrayer ? 1.2 : 1),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: onTap,
              child: Padding(
                padding: compact
                    ? const EdgeInsets.fromLTRB(12, 6, 12, 6)
                    : const EdgeInsets.fromLTRB(12, 10, 12, 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: isPrayer ? 5 : 4,
                      height: double.infinity,
                      decoration: BoxDecoration(
                        color: isPrayer ? cs.primary : typeColor,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (compact)
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    block.title,
                                    style: titleStyle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (isPrayer) ...[
                                  const SizedBox(width: 8),
                                  const _LockedPill(),
                                ],
                              ],
                            )
                          else ...[
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    block.title,
                                    style: titleStyle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (isPrayer) ...[
                                  const SizedBox(width: 8),
                                  const _LockedPill(),
                                ],
                              ],
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Text(_timeRange(block.start, block.end), style: metaStyle),
                                if (canShowTypeBadge) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding:
                                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: cs.surface.withValues(alpha: 0.6),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: cs.outlineVariant.withValues(alpha: 0.6),
                                      ),
                                    ),
                                    child: Text(
                                      block.type.label,
                                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                            color: cs.onSurfaceVariant,
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                          if (lines > 0) ...[
                            const SizedBox(height: 8),
                            ...tasks.take(lines).map(
                                  (t) => Padding(
                                    padding: const EdgeInsets.only(bottom: 4),
                                    child: Text(
                                      '• ${t.title}',
                                      style: taskStyle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                            if (tasks.length > lines && maxH >= 120)
                              Text(
                                '+${tasks.length - lines} more',
                                style: metaStyle,
                              ),
                          ],
                          if (canShowProtectedHint)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                'Protected • tap to view',
                                style: metaStyle?.copyWith(fontWeight: FontWeight.w600),
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (!isPrayer && !compact && maxH >= 64)
                      Padding(
                        padding: const EdgeInsets.only(left: 8, top: 2),
                        child: Icon(Icons.chevron_right, color: cs.onSurfaceVariant),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  String _timeRange(DateTime a, DateTime b) {
    final fmt = DateFormat('HH:mm');
    return '${fmt.format(a)}–${fmt.format(b)}';
  }

  List<ChecklistItem> _previewItems(List<ChecklistItem> items) {
    final out = [...items];
    // prioritize unfinished first, then keep stable order_index.
    out.sort((a, b) {
      final aKey = a.isCompleted ? 1 : 0;
      final bKey = b.isCompleted ? 1 : 0;
      final cmp = aKey.compareTo(bKey);
      if (cmp != 0) return cmp;
      return a.orderIndex.compareTo(b.orderIndex);
    });
    return out;
  }
}

class _LockedPill extends StatelessWidget {
  const _LockedPill();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          cs.primaryContainer.withValues(alpha: 0.55),
          cs.surface,
        ),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: cs.primary.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.lock, size: 14, color: cs.onPrimaryContainer),
          const SizedBox(width: 6),
          Text(
            'Locked',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: cs.onPrimaryContainer,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}

