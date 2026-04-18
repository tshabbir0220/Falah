import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../shared/models/calendar_block.dart';
import '../../shared/models/checklist_item.dart';
import '../../shared/models/prayer.dart';
import '../checklists/checklists_controller.dart';
import 'calendar_block_sheet.dart';
import 'calendar_controller.dart';
import 'timeline_widgets.dart';

class DayTimelineView extends ConsumerStatefulWidget {
  const DayTimelineView({super.key, required this.state});

  final CalendarState state;

  @override
  ConsumerState<DayTimelineView> createState() => _DayTimelineViewState();
}

class _DayTimelineViewState extends ConsumerState<DayTimelineView> {
  final _scrollController = ScrollController();
  bool _jumped = false;

  // Slightly taller than a typical calendar to improve readability on mobile.
  static const double _minuteHeight = 1.5; // 90px/hour
  static const double _labelWidth = 58;
  static const double _bottomScrollPad = 110; // keep FAB from covering last blocks

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _jumpToNowIfNeeded() {
    if (_jumped) return;
    _jumped = true;
    final now = DateTime.now();
    final sameDay = now.year == widget.state.selectedDay.year &&
        now.month == widget.state.selectedDay.month &&
        now.day == widget.state.selectedDay.day;
    if (!sameDay) return;
    final minutes = now.hour * 60 + now.minute;
    final target = (minutes * _minuteHeight) - 180;
    _scrollController.jumpTo(target.clamp(0, _scrollController.position.maxScrollExtent));
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) => _jumpToNowIfNeeded());

    final c = ref.read(calendarControllerProvider.notifier);
    final checklists = ref.watch(checklistsControllerProvider).valueOrNull;
    final day = widget.state.selectedDay;
    final blocks = c.allBlocksForSelectedDay(widget.state);
    final prayerStarts = c.prayerStartMinutesForDay(day);

    return Column(
      children: [
        DayPickerHeader(
          day: day,
          onPrev: () => c.setSelectedDay(day.subtract(const Duration(days: 1))),
          onNext: () => c.setSelectedDay(day.add(const Duration(days: 1))),
          onPick: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: day,
              firstDate: DateTime(2020),
              lastDate: DateTime(2035),
            );
            if (picked != null) await c.setSelectedDay(picked);
          },
          onToday: () => c.setSelectedDay(DateTime.now()),
        ),
        const Divider(height: 1),
        Expanded(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
            ),
            child: SingleChildScrollView(
              controller: _scrollController,
              physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
              child: SizedBox(
                height: (24 * 60 * _minuteHeight) + _bottomScrollPad,
                child: Stack(
                  children: [
                    TimelineGrid(labelWidth: _labelWidth, minuteHeight: _minuteHeight),
                    NowIndicator(
                      day: day,
                      minuteHeight: _minuteHeight,
                      leftInset: _labelWidth + 10,
                    ),
                    Positioned.fill(
                      left: _labelWidth,
                      child: IgnorePointer(
                        child: _PrayerStartLines(
                          items: prayerStarts,
                          minuteHeight: _minuteHeight,
                        ),
                      ),
                    ),
                    Positioned.fill(
                      left: _labelWidth,
                      child: _BlocksLayer(
                        blocks: blocks,
                        itemsForBlock: (b) {
                          final id = b.linkedChecklistId;
                          if (id == null) return const [];
                          return checklists?.itemsFor(id) ?? const [];
                        },
                        minuteHeight: _minuteHeight,
                        onTapBlock: (b) async {
                          await showModalBottomSheet<void>(
                            context: context,
                            isScrollControlled: true,
                            showDragHandle: true,
                            builder: (_) => CalendarBlockSheet(initial: b),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PrayerStartLines extends StatelessWidget {
  const _PrayerStartLines({
    required this.items,
    required this.minuteHeight,
  });

  final List<(Prayer prayer, int minutes)> items;
  final double minuteHeight;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final line = cs.primary.withValues(alpha: 0.55);
    final textStyle = Theme.of(context).textTheme.labelSmall?.copyWith(
          color: cs.onSurfaceVariant,
          fontFeatures: const [FontFeature.tabularFigures()],
          fontWeight: FontWeight.w700,
        );

    String fmt(int minutes) {
      final h = (minutes ~/ 60).toString().padLeft(2, '0');
      final m = (minutes % 60).toString().padLeft(2, '0');
      return '$h:$m';
    }

    return Stack(
      children: [
        for (final it in items)
          Positioned(
            top: it.$2 * minuteHeight,
            left: 0,
            right: 0,
            child: Padding(
              padding: const EdgeInsets.only(left: 10, right: 12),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: cs.surface.withValues(alpha: 0.75),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.55)),
                    ),
                    child: Text('${it.$1.label} ${fmt(it.$2)}', style: textStyle),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Container(height: 1.5, color: line)),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _BlocksLayer extends StatelessWidget {
  const _BlocksLayer({
    required this.blocks,
    required this.itemsForBlock,
    required this.minuteHeight,
    required this.onTapBlock,
  });

  static const double _blockLeftInset = 10;
  static const double _blockRightInset = 12;

  final List<CalendarBlock> blocks;
  final List<ChecklistItem> Function(CalendarBlock) itemsForBlock;
  final double minuteHeight;
  final ValueChanged<CalendarBlock> onTapBlock;

  @override
  Widget build(BuildContext context) {
    // Keep the list stable to help performance on slower devices.
    return Stack(
      children: [
        for (final b in blocks)
          Positioned(
            top: b.startMinutes * minuteHeight,
            height: _blockHeight(b, minuteHeight),
            left: _blockLeftInset,
            right: _blockRightInset,
            child: TimelineBlockCard(
              block: b,
              items: itemsForBlock(b),
              onTap: () => onTapBlock(b),
            ),
          ),
      ],
    );
  }

  double _blockHeight(CalendarBlock b, double minuteHeight) {
    final minutes = (b.endMinutes - b.startMinutes).clamp(5, 24 * 60);
    final h = minutes * minuteHeight;
    // Ensure short blocks still look premium and readable.
    return h.clamp(56, double.infinity);
  }
}

