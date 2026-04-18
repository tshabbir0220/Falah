import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/shared_prefs_provider.dart';
import '../../shared/services/quran_store.dart';
import 'quran_repository.dart';

class QuranState {
  const QuranState({
    required this.surahs,
    required this.translationEnabled,
    required this.bookmark,
  });

  final List<QuranSurah> surahs;
  final bool translationEnabled;
  final QuranBookmark? bookmark;

  QuranState copyWith({
    List<QuranSurah>? surahs,
    bool? translationEnabled,
    QuranBookmark? bookmark,
  }) {
    return QuranState(
      surahs: surahs ?? this.surahs,
      translationEnabled: translationEnabled ?? this.translationEnabled,
      bookmark: bookmark ?? this.bookmark,
    );
  }
}

final quranControllerProvider =
    AsyncNotifierProvider<QuranController, QuranState>(QuranController.new);

class QuranController extends AsyncNotifier<QuranState> {
  late final QuranStore _store;
  final _repo = QuranRepository();

  @override
  Future<QuranState> build() async {
    final prefs = await ref.watch(sharedPreferencesProvider.future);
    _store = QuranStore(prefs);
    final surahs = await _repo.loadSample();
    return QuranState(
      surahs: surahs,
      translationEnabled: _store.loadTranslationEnabled(),
      bookmark: _store.loadBookmark(),
    );
  }

  Future<void> toggleTranslation() async {
    final s = state.valueOrNull;
    if (s == null) return;
    final v = !s.translationEnabled;
    state = AsyncData(s.copyWith(translationEnabled: v));
    await _store.saveTranslationEnabled(v);
  }

  Future<void> setBookmark({required int surahNumber, required int ayahNumber}) async {
    final s = state.valueOrNull;
    if (s == null) return;
    final b = QuranBookmark(surahNumber: surahNumber, ayahNumber: ayahNumber);
    state = AsyncData(s.copyWith(bookmark: b));
    await _store.saveBookmark(b);
  }
}

