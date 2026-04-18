import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'calendar_controller.dart';

class WeekView extends ConsumerWidget {
  const WeekView({super.key, required this.state});
  final CalendarState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(calendarControllerProvider.notifier);
    final day = state.selectedDay;
    final startOfWeek = day.subtract(Duration(days: (day.weekday + 6) % 7)); // Monday
    final days = List.generate(7, (i) => startOfWeek.add(Duration(days: i)));

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Week of ${DateFormat('d MMM').format(startOfWeek)}',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        ...days.map((d) {
          final isSelected = d.year == day.year && d.month == day.month && d.day == day.day;
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Material(
              color: isSelected
                  ? Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.5)
                  : Theme.of(context)
                      .colorScheme
                      .surfaceContainerHighest
                      .withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => c.setSelectedDay(d),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          DateFormat('EEE, d MMM').format(d),
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ),
                      const Icon(Icons.chevron_right),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
        const SizedBox(height: 80),
      ],
    );
  }
}

