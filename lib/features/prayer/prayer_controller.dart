import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../../core/providers/shared_prefs_provider.dart';
import '../../shared/models/prayer.dart';
import '../../shared/models/prayer_log.dart';
import '../../shared/services/prayer_store.dart';
import '../../shared/services/prayer_times_api.dart';

class PrayerState {
  const PrayerState({
    required this.selectedDay,
    required this.times,
    required this.logs,
    required this.city,
    required this.country,
    required this.method,
    required this.useDeviceLocation,
    required this.lastLatitude,
    required this.lastLongitude,
  });

  final DateTime selectedDay;
  final Map<Prayer, TimeOfDay> times;
  final List<PrayerLog> logs;
  final String city;
  final String country;
  final int method;
  final bool useDeviceLocation;
  final double? lastLatitude;
  final double? lastLongitude;

  static const Object _unset = Object();

  PrayerState copyWith({
    DateTime? selectedDay,
    Map<Prayer, TimeOfDay>? times,
    List<PrayerLog>? logs,
    String? city,
    String? country,
    int? method,
    bool? useDeviceLocation,
    Object? lastLatitude = _unset,
    Object? lastLongitude = _unset,
  }) {
    return PrayerState(
      selectedDay: selectedDay ?? this.selectedDay,
      times: times ?? this.times,
      logs: logs ?? this.logs,
      city: city ?? this.city,
      country: country ?? this.country,
      method: method ?? this.method,
      useDeviceLocation: useDeviceLocation ?? this.useDeviceLocation,
      lastLatitude: identical(lastLatitude, _unset) ? this.lastLatitude : lastLatitude as double?,
      lastLongitude:
          identical(lastLongitude, _unset) ? this.lastLongitude : lastLongitude as double?,
    );
  }
}

final prayerControllerProvider =
    AsyncNotifierProvider<PrayerController, PrayerState>(PrayerController.new);

class PrayerController extends AsyncNotifier<PrayerState> {
  static const _api = PrayerTimesApi();
  late PrayerStore _store;

  DateTime _dayOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  /// Human-readable address for geocoding when not using GPS coordinates.
  String _addressLine(String city, String country) {
    final c = city.trim();
    final co = country.trim();
    if (c.isEmpty && co.isEmpty) return 'London, United Kingdom';
    if (c.isEmpty) return co;
    if (co.isEmpty) return c;
    return '$c, $co';
  }

  Future<Map<Prayer, TimeOfDay>> _fetchOnlinePrayerTimes({
    required bool useGps,
    required String city,
    required String country,
    required int persistedMethod,
    required DateTime day,
  }) async {
    Future<Map<Prayer, TimeOfDay>> byCity() async {
      return _api.fetchTimes(
        location: _addressLine(city, country),
        calculationMethodId: persistedMethod,
        date: day,
      );
    }

    if (!useGps) return byCity();

    try {
      final pos = await _tryGetPosition();
      if (pos == null) return byCity();

      final lat = pos.latitude;
      final lng = pos.longitude;
      await _store.saveDeviceLocationPreference(
        useDeviceLocation: true,
        latitude: lat,
        longitude: lng,
      );

      return _api.fetchTimes(
        location: '${lat.toStringAsFixed(6)},${lng.toStringAsFixed(6)}',
        calculationMethodId: persistedMethod,
        date: day,
      );
    } catch (_) {
      return byCity();
    }
  }

  @override
  Future<PrayerState> build() async {
    final prefs = await ref.watch(sharedPreferencesProvider.future);
    _store = PrayerStore(prefs);
    final day = _dayOnly(DateTime.now());
    final city = _store.loadCity();
    final country = _store.loadCountry();
    final method = _store.loadMethod();
    final useGps = _store.loadUseDeviceLocation();
    final lat = _store.loadLastLatitude();
    final lng = _store.loadLastLongitude();

    final times = _store.loadTimes();
    final logs = _store.loadLogs(day, times);

    // Do not await GPS/network here — that can hang indefinitely (emulator GPS, slow API)
    // and leaves the Salah screen stuck on the loading spinner.
    unawaited(_syncPrayerTimesIfStale(day));

    return PrayerState(
      selectedDay: day,
      times: times,
      logs: logs,
      city: city,
      country: country,
      method: method,
      useDeviceLocation: useGps,
      lastLatitude: lat,
      lastLongitude: lng,
    );
  }

  Future<void> _syncPrayerTimesIfStale(DateTime day) async {
    final todayKey = _dayKey(day);
    if (_store.loadLastFetchDay() == todayKey) return;

    try {
      final online = await _fetchOnlinePrayerTimes(
        useGps: _store.loadUseDeviceLocation(),
        city: _store.loadCity(),
        country: _store.loadCountry(),
        persistedMethod: _store.loadMethod(),
        day: day,
      ).timeout(
        const Duration(seconds: 25),
        onTimeout: () => throw TimeoutException('Prayer times fetch timed out'),
      );

      await _store.saveTimes(online);
      await _store.saveLastFetchDay(todayKey);

      final current = state.valueOrNull;
      if (current == null) return;

      final logs = _store.loadLogs(current.selectedDay, online);
      state = AsyncData(
        current.copyWith(
          times: online,
          logs: logs,
          lastLatitude: _store.loadLastLatitude(),
          lastLongitude: _store.loadLastLongitude(),
        ),
      );
      await _store.saveLogs(current.selectedDay, logs);
    } catch (_) {
      // Keep showing cached times; user can pull refresh from app bar.
    }
  }

  String _dayKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> setSelectedDay(DateTime day) async {
    final current = state.valueOrNull;
    if (current == null) return;
    final d = _dayOnly(day);
    final logs = _store.loadLogs(d, current.times);
    state = AsyncData(current.copyWith(selectedDay: d, logs: logs));
  }

  Future<void> markCompleted(Prayer prayer, {DateTime? at}) async {
    final current = state.valueOrNull;
    if (current == null) return;
    final updated = current.logs
        .map((l) => l.prayer == prayer ? l.copyWith(completedAt: at ?? DateTime.now()) : l)
        .toList();
    state = AsyncData(current.copyWith(logs: updated));
    await _store.saveLogs(current.selectedDay, updated);
  }

  Future<void> clearCompletion(Prayer prayer) async {
    final current = state.valueOrNull;
    if (current == null) return;
    final updated =
        current.logs.map((l) => l.prayer == prayer ? l.copyWith(completedAt: null) : l).toList();
    state = AsyncData(current.copyWith(logs: updated));
    await _store.saveLogs(current.selectedDay, updated);
  }

  Future<void> setAdhanTime(Prayer prayer, TimeOfDay time) async {
    final current = state.valueOrNull;
    if (current == null) return;
    final times = {...current.times, prayer: time};
    await _store.saveTimes(times);

    final logs = _store.loadLogs(current.selectedDay, times);
    state = AsyncData(current.copyWith(times: times, logs: logs));
    await _store.saveLogs(current.selectedDay, logs);
  }

  Future<void> refreshTimesFromInternet() async {
    final current = state.valueOrNull;
    if (current == null) return;
    final day = _dayOnly(DateTime.now());
    final online = await _fetchOnlinePrayerTimes(
      useGps: current.useDeviceLocation,
      city: current.city,
      country: current.country,
      persistedMethod: current.method,
      day: day,
    ).timeout(
      const Duration(seconds: 25),
      onTimeout: () => throw TimeoutException('Prayer times fetch timed out'),
    );
    final lat = _store.loadLastLatitude();
    final lng = _store.loadLastLongitude();
    await _store.saveTimes(online);
    await _store.saveLastFetchDay(_dayKey(day));

    final logs = _store.loadLogs(current.selectedDay, online);
    state = AsyncData(
      current.copyWith(
        times: online,
        logs: logs,
        lastLatitude: lat,
        lastLongitude: lng,
      ),
    );
    await _store.saveLogs(current.selectedDay, logs);
  }

  Future<void> updateLocationSettings({
    required bool useDeviceLocation,
    required String city,
    required String country,
    required int method,
  }) async {
    final current = state.valueOrNull;
    if (current == null) return;
    await _store.saveLocation(city: city, country: country, method: method);

    double? lat = current.lastLatitude;
    double? lng = current.lastLongitude;
    if (useDeviceLocation) {
      final pos = await _tryGetPosition();
      lat = pos?.latitude;
      lng = pos?.longitude;
    }

    await _store.saveDeviceLocationPreference(
      useDeviceLocation: useDeviceLocation,
      latitude: lat,
      longitude: lng,
    );

    state = AsyncData(
      current.copyWith(
        city: city,
        country: country,
        method: method,
        useDeviceLocation: useDeviceLocation,
        lastLatitude: lat,
        lastLongitude: lng,
      ),
    );
  }

  Future<Position?> _tryGetPosition() async {
    final enabled = await Geolocator.isLocationServiceEnabled();
    if (!enabled) return null;

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return null;
    }

    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium,
        distanceFilter: 0,
      ),
    ).timeout(
      const Duration(seconds: 12),
      onTimeout: () => throw TimeoutException('GPS fix timed out'),
    );
  }

  Map<PrayerStatus, int> weeklyStats() {
    final current = state.valueOrNull;
    if (current == null) return const {};
    final times = current.times;
    final counts = <PrayerStatus, int>{};
    for (int i = 0; i < 7; i++) {
      final day = current.selectedDay.subtract(Duration(days: i));
      final logs = _store.loadLogs(day, times);
      for (final l in logs) {
        final st = l.completedAt == null ? PrayerStatus.missed : l.status(day);
        counts[st] = (counts[st] ?? 0) + 1;
      }
    }
    return counts;
  }
}

