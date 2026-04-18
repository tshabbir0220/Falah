import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'calendar_controller.dart';
import 'calendar_block_sheet.dart';
import 'day_timeline_view.dart';
import 'week_view.dart';

class CalendarScreen extends ConsumerWidget {
  const CalendarScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncState = ref.watch(calendarControllerProvider);

    return asyncState.when(
      loading: () => Scaffold(
        appBar: AppBar(title: const Text('Calendar')),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (e, st) => Scaffold(
        appBar: AppBar(title: const Text('Calendar')),
        body: Center(child: Text('Failed to load calendar: $e')),
      ),
      data: (s) {
        final c = ref.read(calendarControllerProvider.notifier);
        return Scaffold(
          appBar: AppBar(
            title: const Text('Calendar'),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .surfaceContainerHighest
                        .withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: Theme.of(context)
                          .colorScheme
                          .outlineVariant
                          .withValues(alpha: 0.6),
                    ),
                  ),
                  child: SegmentedButton<CalendarViewMode>(
                    style: ButtonStyle(
                      visualDensity: VisualDensity.compact,
                      padding: const WidgetStatePropertyAll(
                        EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                      ),
                      shape: WidgetStatePropertyAll(
                        RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                      ),
                    ),
                    segments: const [
                      ButtonSegment(
                        value: CalendarViewMode.day,
                        label: Text('Day'),
                        icon: Icon(Icons.today),
                      ),
                      ButtonSegment(
                        value: CalendarViewMode.week,
                        label: Text('Week'),
                        icon: Icon(Icons.view_week_outlined),
                      ),
                    ],
                    selected: {s.viewMode},
                    onSelectionChanged: (v) => c.setViewMode(v.first),
                  ),
                ),
              ),
            ],
          ),
          body: switch (s.viewMode) {
            CalendarViewMode.day => DayTimelineView(state: s),
            CalendarViewMode.week => WeekView(state: s),
          },
          floatingActionButton: FloatingActionButton.extended(
            elevation: 0,
            backgroundColor: Theme.of(context).colorScheme.primaryContainer,
            foregroundColor: Theme.of(context).colorScheme.onPrimaryContainer,
            onPressed: () async {
              final now = DateTime.now();
              final start = TimeOfDay.fromDateTime(now);
              final end = TimeOfDay.fromDateTime(now.add(const Duration(minutes: 60)));
              final startDt = DateTime(
                s.selectedDay.year,
                s.selectedDay.month,
                s.selectedDay.day,
                start.hour,
                start.minute,
              );
              final endDt = DateTime(
                s.selectedDay.year,
                s.selectedDay.month,
                s.selectedDay.day,
                end.hour,
                end.minute,
              );
              final block = c.newEmptyBlock(day: s.selectedDay, start: startDt, end: endDt);
              await showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                showDragHandle: true,
                builder: (_) => CalendarBlockSheet(initial: block),
              );
            },
            icon: const Icon(Icons.add),
            label: const Text('Add block'),
          ),
        );
      },
    );
  }
}


