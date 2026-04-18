import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_colors.dart';
import '../../shared/models/prayer.dart';
import '../../shared/models/prayer_log.dart';
import 'prayer_controller.dart';

class PrayerScreen extends ConsumerWidget {
  const PrayerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncState = ref.watch(prayerControllerProvider);

    return asyncState.when(
      loading: () => Scaffold(
        appBar: AppBar(title: const Text('Prayer tracker')),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (e, st) => Scaffold(
        appBar: AppBar(title: const Text('Prayer tracker')),
        body: Center(child: Text('Failed to load: $e')),
      ),
      data: (s) {
        final c = ref.read(prayerControllerProvider.notifier);
        final dateLabel = DateFormat('EEE, d MMM').format(s.selectedDay);
        final stats = c.weeklyStats();

        return Scaffold(
          appBar: AppBar(
            title: const Text('Prayer tracker'),
            actions: [
              IconButton(
                tooltip: 'Update prayer times online',
                icon: const Icon(Icons.cloud_sync_outlined),
                onPressed: () async {
                  try {
                    await c.refreshTimesFromInternet();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Prayer times updated')),
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Failed to update: $e')),
                      );
                    }
                  }
                },
              ),
              IconButton(
                tooltip: 'Location settings',
                icon: const Icon(Icons.location_on_outlined),
                onPressed: () async {
                  final out = await showDialog<_LocationResult>(
                    context: context,
                    builder: (_) => _LocationDialog(
                      useDeviceLocation: s.useDeviceLocation,
                      city: s.city,
                      country: s.country,
                      method: s.method,
                    ),
                  );
                  if (out == null) return;
                  await c.updateLocationSettings(
                    useDeviceLocation: out.useDeviceLocation,
                    city: out.city,
                    country: out.country,
                    method: out.method,
                  );
                },
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _DayHeader(
                title: dateLabel,
                onPrev: () => c.setSelectedDay(s.selectedDay.subtract(const Duration(days: 1))),
                onNext: () => c.setSelectedDay(s.selectedDay.add(const Duration(days: 1))),
                onPick: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: s.selectedDay,
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2035),
                  );
                  if (picked != null) await c.setSelectedDay(picked);
                },
              ),
              const SizedBox(height: 8),
              Text('Today', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 8),
              ...s.logs.map((l) => _PrayerRow(day: s.selectedDay, log: l)),
              const SizedBox(height: 16),
              Text('Prayer times', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 6),
              Text(
                s.useDeviceLocation
                    ? 'Source: Adhan library, Hanafi Asr (GPS${s.lastLatitude == null || s.lastLongitude == null ? '' : ' • ${s.lastLatitude!.toStringAsFixed(3)}, ${s.lastLongitude!.toStringAsFixed(3)}'})'
                    : 'Source: Adhan library, Hanafi Asr (city: ${s.city}, ${s.country})',
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 8),
              ...Prayer.values.map(
                (p) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(p.label),
                  subtitle: Text('Adhan: ${_fmtTime(s.times[p]!)}'),
                  trailing: const Icon(Icons.edit_outlined),
                  onTap: () async {
                    final picked = await showTimePicker(
                      context: context,
                      initialTime: s.times[p]!,
                    );
                    if (picked != null) await c.setAdhanTime(p, picked);
                  },
                ),
              ),
              const SizedBox(height: 16),
              Text('Last 7 days', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 8),
              _StatsChipRow(stats: stats),
              const SizedBox(height: 80),
            ],
          ),
        );
      },
    );
  }
}

class _LocationResult {
  const _LocationResult({
    required this.useDeviceLocation,
    required this.city,
    required this.country,
    required this.method,
  });
  final bool useDeviceLocation;
  final String city;
  final String country;
  final int method;
}

class _LocationDialog extends StatefulWidget {
  const _LocationDialog({
    required this.useDeviceLocation,
    required this.city,
    required this.country,
    required this.method,
  });

  final bool useDeviceLocation;
  final String city;
  final String country;
  final int method;

  @override
  State<_LocationDialog> createState() => _LocationDialogState();
}

class _LocationDialogState extends State<_LocationDialog> {
  late final _city = TextEditingController(text: widget.city);
  late final _country = TextEditingController(text: widget.country);
  late int _method = widget.method;
  late bool _useGps = widget.useDeviceLocation;

  @override
  void dispose() {
    _city.dispose();
    _country.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Prayer times location'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Use phone location (GPS)'),
              subtitle: const Text('Recommended for accurate prayer times while traveling.'),
              value: _useGps,
              onChanged: (v) => setState(() => _useGps = v),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _city,
              enabled: !_useGps,
              decoration: const InputDecoration(labelText: 'City (fallback)'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _country,
              enabled: !_useGps,
              decoration: const InputDecoration(labelText: 'Country (fallback)'),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<int>(
              initialValue: _method,
              items: const [
                DropdownMenuItem(value: 1, child: Text('Karachi (method 1)')),
                DropdownMenuItem(value: 2, child: Text('ISNA (method 2)')),
                DropdownMenuItem(value: 3, child: Text('MWL (method 3)')),
                DropdownMenuItem(value: 4, child: Text('Umm al-Qura (method 4)')),
                DropdownMenuItem(value: 5, child: Text('Egyptian (method 5)')),
                DropdownMenuItem(value: 8, child: Text('Gulf (method 8)')),
              ],
              onChanged: (v) => setState(() => _method = v ?? _method),
              decoration: const InputDecoration(labelText: 'Calculation method'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
        FilledButton(
          onPressed: () {
            final city = _city.text.trim();
            final country = _country.text.trim();
            if (!_useGps && (city.isEmpty || country.isEmpty)) return;
            Navigator.of(context).pop(
              _LocationResult(
                useDeviceLocation: _useGps,
                city: city.isEmpty ? widget.city : city,
                country: country.isEmpty ? widget.country : country,
                method: _method,
              ),
            );
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _PrayerRow extends ConsumerWidget {
  const _PrayerRow({required this.day, required this.log});

  final DateTime day;
  final PrayerLog log;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final completed = log.completedAt != null;
    final delay = log.delayMinutes(day);
    final st = completed ? log.status(day) : PrayerStatus.missed;

    final cs = Theme.of(context).colorScheme;
    final color = switch (st) {
      PrayerStatus.onTime => AppColors.success,
      PrayerStatus.slightDelay => AppColors.warning,
      PrayerStatus.late => AppColors.danger,
      PrayerStatus.missed => cs.onSurfaceVariant,
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: cs.surfaceContainerHighest.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _openPrayerLogSheet(context, ref, day, log, completed),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(log.prayer.label, style: Theme.of(context).textTheme.titleSmall),
                      const SizedBox(height: 2),
                      Text(
                        'Adhan ${_fmtMinutes(log.adhanMinutes)}'
                        '${completed ? ' • done ${DateFormat('HH:mm').format(log.completedAt!)}' : ''}',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: cs.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                if (completed)
                  Text(
                    delay == null ? '' : '${delay >= 0 ? '+' : ''}$delay m',
                    style: Theme.of(context)
                        .textTheme
                        .labelMedium
                        ?.copyWith(color: cs.onSurfaceVariant),
                  )
                else
                  Text(
                    'Tap to record',
                    style: Theme.of(context)
                        .textTheme
                        .labelMedium
                        ?.copyWith(color: cs.onSurfaceVariant),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _fmtMinutes(int minutes) {
    final h = (minutes ~/ 60).toString().padLeft(2, '0');
    final m = (minutes % 60).toString().padLeft(2, '0');
    return '$h:$m';
  }
}

/// Lets the user record when they actually prayed (not only "right now") so delay stats stay honest.
Future<void> _openPrayerLogSheet(
  BuildContext context,
  WidgetRef ref,
  DateTime day,
  PrayerLog log,
  bool completed,
) async {
  final c = ref.read(prayerControllerProvider.notifier);
  final isToday = DateUtils.isSameDay(day, DateTime.now());
  final adhanTod = TimeOfDay(hour: log.adhanMinutes ~/ 60, minute: log.adhanMinutes % 60);

  Future<void> pickTimeAndMark({DateTime? initialForPicker}) async {
    final initial = initialForPicker != null
        ? TimeOfDay.fromDateTime(initialForPicker)
        : (isToday ? TimeOfDay.fromDateTime(DateTime.now()) : adhanTod);
    final t = await showTimePicker(
      context: context,
      initialTime: initial,
      helpText: 'When did you pray?',
    );
    if (t == null || !context.mounted) return;
    final at = DateTime(day.year, day.month, day.day, t.hour, t.minute);
    await c.markCompleted(log.prayer, at: at);
  }

  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (ctx) {
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
              child: Text(
                completed ? log.prayer.label : 'Mark ${log.prayer.label}',
                style: Theme.of(ctx).textTheme.titleMedium,
              ),
            ),
            if (!completed) ...[
              if (isToday)
                ListTile(
                  leading: const Icon(Icons.more_time_outlined),
                  title: const Text('Just now'),
                  subtitle: const Text('Marking immediately after salah'),
                  onTap: () async {
                    Navigator.pop(ctx);
                    await c.markCompleted(log.prayer);
                  },
                ),
              ListTile(
                leading: const Icon(Icons.schedule_outlined),
                title: const Text('Choose time…'),
                subtitle: Text(
                  isToday
                      ? 'If you already prayed earlier'
                      : 'Time you prayed on this day',
                ),
                onTap: () async {
                  Navigator.pop(ctx);
                  await pickTimeAndMark();
                },
              ),
            ] else ...[
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('Change time…'),
                subtitle: log.completedAt != null
                    ? Text(DateFormat('HH:mm').format(log.completedAt!))
                    : null,
                onTap: () async {
                  Navigator.pop(ctx);
                  await pickTimeAndMark(initialForPicker: log.completedAt);
                },
              ),
              ListTile(
                leading: Icon(Icons.undo_outlined, color: Theme.of(ctx).colorScheme.error),
                title: Text('Clear mark', style: TextStyle(color: Theme.of(ctx).colorScheme.error)),
                onTap: () async {
                  Navigator.pop(ctx);
                  await c.clearCompletion(log.prayer);
                },
              ),
            ],
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            const SizedBox(height: 8),
          ],
        ),
      );
    },
  );
}

class _StatsChipRow extends StatelessWidget {
  const _StatsChipRow({required this.stats});
  final Map<PrayerStatus, int> stats;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    int v(PrayerStatus s) => stats[s] ?? 0;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _Chip(label: 'On time', value: v(PrayerStatus.onTime), color: AppColors.success),
        _Chip(label: 'Slight', value: v(PrayerStatus.slightDelay), color: AppColors.warning),
        _Chip(label: 'Late', value: v(PrayerStatus.late), color: AppColors.danger),
        _Chip(label: 'Missed', value: v(PrayerStatus.missed), color: cs.onSurfaceVariant),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.value, required this.color});
  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text('$label • $value'),
    );
  }
}

class _DayHeader extends StatelessWidget {
  const _DayHeader({
    required this.title,
    required this.onPrev,
    required this.onNext,
    required this.onPick,
  });

  final String title;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(onPressed: onPrev, icon: const Icon(Icons.chevron_left)),
        Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onPick,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
              child: Text(title, style: Theme.of(context).textTheme.titleMedium),
            ),
          ),
        ),
        IconButton(onPressed: onNext, icon: const Icon(Icons.chevron_right)),
      ],
    );
  }
}

String _fmtTime(TimeOfDay t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

