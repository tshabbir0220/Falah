import 'dart:convert';

import 'package:adhan/adhan.dart' as adhan;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../models/prayer.dart';

/// Local prayer times using the [adhan](https://pub.dev/packages/adhan) library (batoulapps Adhan port).
///
/// Quran Majeed’s prayer flow (see e.g. community write-ups) uses the same stack: `adhan` with
/// `CalculationMethod.karachi` and `Madhab.hanafi` for Asr. We keep **Hanafi Asr** to match that
/// setup; the user’s **calculation method** dropdown still switches Fajr/Isha angles (MWL, ISNA, etc.).
class PrayerTimesApi {
  const PrayerTimesApi();

  static final _coordPattern = RegExp(r'^-?\d+(\.\d+)?,-?\d+(\.\d+)?$');

  /// [calculationMethodId] matches the location dialog (1–5, 8), mapped to [adhan.CalculationMethod].
  Future<Map<Prayer, TimeOfDay>> fetchTimes({
    required String location,
    required int calculationMethodId,
    required DateTime date,
  }) async {
    final coords = await _resolveCoordinates(location).timeout(
      const Duration(seconds: 25),
      onTimeout: () => throw Exception('Location lookup timed out'),
    );

    final params = _calculationMethodFromPersisted(calculationMethodId).getParameters()
      ..madhab = adhan.Madhab.hanafi;

    final day = DateTime(date.year, date.month, date.day);
    final dc = adhan.DateComponents(day.year, day.month, day.day);
    final times = adhan.PrayerTimes(coords, dc, params);

    TimeOfDay pick(DateTime dt) => TimeOfDay(hour: dt.hour, minute: dt.minute);

    return {
      Prayer.fajr: pick(times.fajr),
      Prayer.dhuhr: pick(times.dhuhr),
      Prayer.asr: pick(times.asr),
      Prayer.maghrib: pick(times.maghrib),
      Prayer.isha: pick(times.isha),
    };
  }

  Future<adhan.Coordinates> _resolveCoordinates(String location) async {
    final t = location.trim();
    if (_coordPattern.hasMatch(t)) {
      final parts = t.split(',');
      final lat = double.parse(parts[0].trim());
      final lng = double.parse(parts[1].trim());
      return adhan.Coordinates(lat, lng);
    }
    // HTTP geocoding avoids `package:geocoding` native plugins (MissingPluginException
    // after hot reload, or unsupported platforms).
    return _coordinatesFromOpenMeteo(t);
  }

  /// Open-Meteo geocoding — no API key, pure HTTPS.
  Future<adhan.Coordinates> _coordinatesFromOpenMeteo(String address) async {
    final uri = Uri.https('geocoding-api.open-meteo.com', '/v1/search', {
      'name': address,
      'count': '1',
      'language': 'en',
      'format': 'json',
    });
    final res = await http.get(uri).timeout(
          const Duration(seconds: 20),
          onTimeout: () => throw Exception('Geocoding request timed out'),
        );
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('Geocoding failed (${res.statusCode})');
    }
    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    final results = decoded['results'] as List<dynamic>?;
    if (results == null || results.isEmpty) {
      throw Exception('Could not find coordinates for "$address"');
    }
    final r = results.first as Map<String, dynamic>;
    final lat = (r['latitude'] as num).toDouble();
    final lng = (r['longitude'] as num).toDouble();
    return adhan.Coordinates(lat, lng);
  }

  /// Aligns with prior Aladhan API ids in the app UI (1 Karachi … 8 Gulf).
  adhan.CalculationMethod _calculationMethodFromPersisted(int id) {
    switch (id) {
      case 1:
        return adhan.CalculationMethod.karachi;
      case 2:
        return adhan.CalculationMethod.north_america;
      case 3:
        return adhan.CalculationMethod.muslim_world_league;
      case 4:
        return adhan.CalculationMethod.umm_al_qura;
      case 5:
        return adhan.CalculationMethod.egyptian;
      case 8:
        return adhan.CalculationMethod.dubai;
      default:
        return adhan.CalculationMethod.muslim_world_league;
    }
  }
}
