import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'quran_controller.dart';
import 'quran_repository.dart';

class QuranScreen extends ConsumerWidget {
  const QuranScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncState = ref.watch(quranControllerProvider);

    return asyncState.when(
      loading: () => Scaffold(
        appBar: AppBar(title: const Text('Quran')),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (e, st) => Scaffold(
        appBar: AppBar(title: const Text('Quran')),
        body: Center(child: Text('Failed to load: $e')),
      ),
      data: (s) {
        final c = ref.read(quranControllerProvider.notifier);
        final bookmarkText = s.bookmark == null
            ? 'No bookmark'
            : 'Bookmark: Surah ${s.bookmark!.surahNumber} • Ayah ${s.bookmark!.ayahNumber}';

        return Scaffold(
          appBar: AppBar(
            title: const Text('Quran'),
            actions: [
              IconButton(
                tooltip: s.translationEnabled ? 'Hide translation' : 'Show translation',
                onPressed: () => c.toggleTranslation(),
                icon: Icon(
                  s.translationEnabled ? Icons.translate : Icons.translate_outlined,
                ),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(bookmarkText, style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: 12),
              Text('Surahs', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 8),
              ...s.surahs.map(
                (surah) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    title: Text('${surah.number}. ${surah.nameEnglish}'),
                    subtitle: Text(surah.nameArabic),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => _ReaderScreen(surah: surah),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 80),
            ],
          ),
        );
      },
    );
  }
}

class _ReaderScreen extends ConsumerStatefulWidget {
  const _ReaderScreen({required this.surah});
  final QuranSurah surah;

  @override
  ConsumerState<_ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends ConsumerState<_ReaderScreen> {
  int _index = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = ref.read(quranControllerProvider).valueOrNull;
    final b = s?.bookmark;
    if (b != null && b.surahNumber == widget.surah.number) {
      final i = widget.surah.ayahs.indexWhere((a) => a.n == b.ayahNumber);
      if (i >= 0) _index = i;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(quranControllerProvider).value!;
    final c = ref.read(quranControllerProvider.notifier);
    final ayah = widget.surah.ayahs[_index];

    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.surah.number}. ${widget.surah.nameEnglish}'),
        actions: [
          IconButton(
            tooltip: 'Bookmark',
            onPressed: () => c.setBookmark(
              surahNumber: widget.surah.number,
              ayahNumber: ayah.n,
            ),
            icon: const Icon(Icons.bookmark_add_outlined),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.surah.nameArabic,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 14),
            Text(
              ayah.ar,
              textAlign: TextAlign.end,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    height: 1.8,
                    fontFeatures: const [FontFeature.enable('liga')],
                  ),
            ),
            if (s.translationEnabled) ...[
              const SizedBox(height: 10),
              Text(
                ayah.en,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ],
            const Spacer(),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _index == 0 ? null : () => setState(() => _index -= 1),
                    icon: const Icon(Icons.chevron_left),
                    label: const Text('Prev'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _index == widget.surah.ayahs.length - 1
                        ? null
                        : () => setState(() => _index += 1),
                    icon: const Icon(Icons.chevron_right),
                    label: const Text('Next'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Ayah ${ayah.n} • ${DateFormat('HH:mm').format(DateTime.now())}',
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .labelSmall
                  ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

