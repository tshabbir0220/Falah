import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'dhikr_controller.dart';

class DhikrScreen extends ConsumerWidget {
  const DhikrScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncState = ref.watch(dhikrControllerProvider);

    return asyncState.when(
      loading: () => Scaffold(
        appBar: AppBar(title: const Text('Dhikr')),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (e, st) => Scaffold(
        appBar: AppBar(title: const Text('Dhikr')),
        body: Center(child: Text('Failed to load: $e')),
      ),
      data: (s) {
        final c = ref.read(dhikrControllerProvider.notifier);
        final target = s.target;
        final progress = target == null ? null : '${s.count}/$target';

        return Scaffold(
          appBar: AppBar(
            title: const Text('Dhikr'),
            actions: [
              IconButton(
                tooltip: 'Reset',
                onPressed: () => c.reset(saveSession: true),
                icon: const Icon(Icons.restart_alt),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(s.title, style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 6),
              Text(
                progress ?? 'Count: ${s.count}',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 180,
                child: FilledButton.tonal(
                  onPressed: () => c.increment(),
                  child: Text(
                    s.count.toString(),
                    style: Theme.of(context).textTheme.displayMedium,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text('Presets', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final p in s.presets)
                    OutlinedButton(
                      onPressed: () => c.setPreset(p),
                      child: Text('${p.title} (${p.target})'),
                    ),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final title = await _askCustomDhikr(context);
                      if (title != null && title.trim().isNotEmpty) {
                        await c.setCustomTitle(title);
                      }
                    },
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Custom'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text('Today', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 8),
              if (s.history.isEmpty)
                Text(
                  'No sessions saved yet. Tap reset to save the current session.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              for (final session in s.history)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    title: Text(session.title),
                    subtitle: Text(
                      '${session.count} • ${DateFormat('HH:mm').format(session.startedAt)}–${DateFormat('HH:mm').format(session.endedAt)}',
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

Future<String?> _askCustomDhikr(BuildContext context) async {
  final controller = TextEditingController();
  try {
    return showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Custom dhikr'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(hintText: 'e.g. SubhanAllahi wa bihamdih'),
            autofocus: true,
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(controller.text),
              child: const Text('Use'),
            ),
          ],
        );
      },
    );
  } finally {
    controller.dispose();
  }
}

