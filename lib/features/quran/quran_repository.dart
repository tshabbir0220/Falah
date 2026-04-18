import 'dart:convert';

import 'package:flutter/services.dart';

class QuranAyah {
  const QuranAyah({required this.n, required this.ar, required this.en});
  final int n;
  final String ar;
  final String en;
}

class QuranSurah {
  const QuranSurah({
    required this.number,
    required this.nameArabic,
    required this.nameEnglish,
    required this.ayahs,
  });

  final int number;
  final String nameArabic;
  final String nameEnglish;
  final List<QuranAyah> ayahs;
}

class QuranRepository {
  Future<List<QuranSurah>> loadSample() async {
    final raw = await rootBundle.loadString('assets/quran_sample.json');
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final surahs = (decoded['surahs'] as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .map((s) {
      final ayahs = (s['ayahs'] as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .map((a) => QuranAyah(
                n: a['n'] as int,
                ar: a['ar'] as String,
                en: a['en'] as String,
              ))
          .toList();
      return QuranSurah(
        number: s['number'] as int,
        nameArabic: s['nameArabic'] as String,
        nameEnglish: s['nameEnglish'] as String,
        ayahs: ayahs,
      );
    }).toList();

    surahs.sort((a, b) => a.number.compareTo(b.number));
    return surahs;
  }
}

