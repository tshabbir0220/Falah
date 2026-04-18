import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/prayer.dart';
import '../models/prayer_log.dart';
import 'day_key.dart';

class PrayerStore {
  PrayerStore(this._prefs);
  final SharedPreferences _prefs;

  static const _timesKey = 'prayer_times_v1'; // map prayer->"HH:mm"
  static const _cityKey = 'prayer_city_v1';
  static const _countryKey = 'prayer_country_v1';
  static const _methodKey = 'prayer_method_v1';
  static const _useGpsKey = 'prayer_use_gps_v1';
  static const _latKey = 'prayer_last_lat_v1';
  static const _lngKey = 'prayer_last_lng_v1';
  static const _lastFetchDayKey = 'prayer_last_fetch_day_v1'; // yyyy-mm-dd
  static const _logsPrefix = 'prayer_logs_v1_'; // yyyy-mm-dd

  Map<Prayer, TimeOfDay> loadTimes() {
    final raw = _prefs.getString(_timesKey);
    if (raw == null || raw.isEmpty) {
      return const {
        Prayer.fajr: TimeOfDay(hour: 5, minute: 0),
        Prayer.dhuhr: TimeOfDay(hour: 12, minute: 30),
        Prayer.asr: TimeOfDay(hour: 15, minute: 45),
        Prayer.maghrib: TimeOfDay(hour: 18, minute: 30),
        Prayer.isha: TimeOfDay(hour: 20, minute: 0),
      };
    }
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    TimeOfDay parse(String hhmm) {
      final parts = hhmm.split(':');
      return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
    }

    return {
      for (final p in Prayer.values)
        p: parse((decoded[p.name] as String?) ?? _defaultFor(p)),
    };
  }

  String _defaultFor(Prayer p) {
    return switch (p) {
      Prayer.fajr => '05:00',
      Prayer.dhuhr => '12:30',
      Prayer.asr => '15:45',
      Prayer.maghrib => '18:30',
      Prayer.isha => '20:00',
    };
  }

  Future<void> saveTimes(Map<Prayer, TimeOfDay> times) async {
    String fmt(TimeOfDay t) =>
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
    final json = {for (final e in times.entries) e.key.name: fmt(e.value)};
    await _prefs.setString(_timesKey, jsonEncode(json));
  }

  String loadCity() => _prefs.getString(_cityKey) ?? 'Karachi';
  String loadCountry() => _prefs.getString(_countryKey) ?? 'Pakistan';
  int loadMethod() => _prefs.getInt(_methodKey) ?? 1;

  bool loadUseDeviceLocation() => _prefs.getBool(_useGpsKey) ?? true;

  double? loadLastLatitude() {
    final v = _prefs.getString(_latKey);
    if (v == null || v.isEmpty) return null;
    return double.tryParse(v);
  }

  double? loadLastLongitude() {
    final v = _prefs.getString(_lngKey);
    if (v == null || v.isEmpty) return null;
    return double.tryParse(v);
  }

  Future<void> saveLocation({
    required String city,
    required String country,
    required int method,
  }) async {
    await _prefs.setString(_cityKey, city);
    await _prefs.setString(_countryKey, country);
    await _prefs.setInt(_methodKey, method);
  }

  Future<void> saveDeviceLocationPreference({
    required bool useDeviceLocation,
    double? latitude,
    double? longitude,
  }) async {
    await _prefs.setBool(_useGpsKey, useDeviceLocation);
    if (latitude == null) {
      await _prefs.remove(_latKey);
    } else {
      await _prefs.setString(_latKey, latitude.toString());
    }
    if (longitude == null) {
      await _prefs.remove(_lngKey);
    } else {
      await _prefs.setString(_lngKey, longitude.toString());
    }
  }

  String? loadLastFetchDay() => _prefs.getString(_lastFetchDayKey);
  Future<void> saveLastFetchDay(String dayKey) async {
    await _prefs.setString(_lastFetchDayKey, dayKey);
  }

  List<PrayerLog> loadLogs(DateTime day, Map<Prayer, TimeOfDay> times) {
    final raw = _prefs.getString('$_logsPrefix${dayKey(day)}');
    if (raw == null || raw.isEmpty) {
      return Prayer.values
          .map((p) => PrayerLog(
                prayer: p,
                adhanMinutes: times[p]!.hour * 60 + times[p]!.minute,
                completedAt: null,
              ))
          .toList();
    }
    final decoded = jsonDecode(raw) as List<dynamic>;
    final logs = decoded.map((e) => PrayerLog.fromJson(e as Map<String, dynamic>)).toList();
    // Ensure all prayers exist; also refresh adhanMinutes from current times.
    final byPrayer = {for (final l in logs) l.prayer: l};
    return Prayer.values
        .map((p) {
          final base = byPrayer[p] ??
              PrayerLog(
                prayer: p,
                adhanMinutes: times[p]!.hour * 60 + times[p]!.minute,
                completedAt: null,
              );
          return base.copyWith(adhanMinutes: times[p]!.hour * 60 + times[p]!.minute);
        })
        .toList();
  }

  Future<void> saveLogs(DateTime day, List<PrayerLog> logs) async {
    final raw = jsonEncode(logs.map((l) => l.toJson()).toList());
    await _prefs.setString('$_logsPrefix${dayKey(day)}', raw);
  }
}

