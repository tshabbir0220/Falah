import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class QuranBookmark {
  const QuranBookmark({required this.surahNumber, required this.ayahNumber});

  final int surahNumber;
  final int ayahNumber;

  Map<String, dynamic> toJson() => {
        'surahNumber': surahNumber,
        'ayahNumber': ayahNumber,
      };

  static QuranBookmark fromJson(Map<String, dynamic> json) {
    return QuranBookmark(
      surahNumber: json['surahNumber'] as int,
      ayahNumber: json['ayahNumber'] as int,
    );
  }
}

class QuranStore {
  QuranStore(this._prefs);
  final SharedPreferences _prefs;

  static const _bookmarkKey = 'quran_bookmark_v1';
  static const _translationKey = 'quran_translation_enabled_v1';

  QuranBookmark? loadBookmark() {
    final raw = _prefs.getString(_bookmarkKey);
    if (raw == null || raw.isEmpty) return null;
    return QuranBookmark.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> saveBookmark(QuranBookmark b) async {
    await _prefs.setString(_bookmarkKey, jsonEncode(b.toJson()));
  }

  bool loadTranslationEnabled() => _prefs.getBool(_translationKey) ?? true;

  Future<void> saveTranslationEnabled(bool v) async {
    await _prefs.setBool(_translationKey, v);
  }
}

