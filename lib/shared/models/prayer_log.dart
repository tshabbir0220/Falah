import 'prayer.dart';

enum PrayerStatus { onTime, slightDelay, late, missed }

class PrayerLog {
  const PrayerLog({
    required this.prayer,
    required this.adhanMinutes,
    required this.completedAt,
  });

  final Prayer prayer;
  final int adhanMinutes; // minutes since midnight
  final DateTime? completedAt;

  int? delayMinutes(DateTime day) {
    if (completedAt == null) return null;
    final adhan = DateTime(day.year, day.month, day.day)
        .add(Duration(minutes: adhanMinutes));
    return completedAt!.difference(adhan).inMinutes;
  }

  PrayerStatus status(DateTime day) {
    final d = delayMinutes(day);
    if (d == null) return PrayerStatus.missed;
    if (d <= 10) return PrayerStatus.onTime;
    if (d <= 30) return PrayerStatus.slightDelay;
    return PrayerStatus.late;
  }

  static const _sentinel = Object();

  PrayerLog copyWith({int? adhanMinutes, Object? completedAt = _sentinel}) {
    return PrayerLog(
      prayer: prayer,
      adhanMinutes: adhanMinutes ?? this.adhanMinutes,
      completedAt: identical(completedAt, _sentinel)
          ? this.completedAt
          : completedAt as DateTime?,
    );
  }

  Map<String, dynamic> toJson() => {
        'prayer': prayer.name,
        'adhanMinutes': adhanMinutes,
        'completedAt': completedAt?.toIso8601String(),
      };

  static PrayerLog fromJson(Map<String, dynamic> json) {
    return PrayerLog(
      prayer: Prayer.values.byName(json['prayer'] as String),
      adhanMinutes: json['adhanMinutes'] as int,
      completedAt: (json['completedAt'] as String?) == null
          ? null
          : DateTime.parse(json['completedAt'] as String),
    );
  }
}

