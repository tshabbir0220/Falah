import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/routing/app_routes.dart';
import '../checklists/checklists_controller.dart';
import '../../shared/models/checklist.dart';

class ChecklistScreen extends ConsumerWidget {
  const ChecklistScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncState = ref.watch(checklistsControllerProvider);

    return asyncState.when(
      loading: () => Scaffold(
        appBar: AppBar(title: const Text('Checklists')),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (e, st) => Scaffold(
        appBar: AppBar(title: const Text('Checklists')),
        body: Center(child: Text('Failed to load: $e')),
      ),
      data: (s) {
        final independent = s.checklists.where((c) => c.type == ChecklistType.independent).toList();
        final linked = s.checklists.where((c) => c.type == ChecklistType.blockLinked).toList();

        return Scaffold(
          appBar: AppBar(title: const Text('Checklists')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('Independent', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 8),
              if (independent.isEmpty)
                Text(
                  'Create a checklist to capture tasks without making a calendar block first.',
                  style: Theme.of(context).textTheme.bodyMedium,
                )
              else
                ...independent.map((c) => _ChecklistTile(checklist: c)),
              const SizedBox(height: 20),
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                childrenPadding: EdgeInsets.zero,
                title: Text('Block-linked', style: Theme.of(context).textTheme.titleSmall),
                subtitle: Text(
                  'Checklists created from calendar blocks',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                children: [
                  if (linked.isEmpty)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          'No block-linked checklists yet. Open a block and create one.',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                    )
                  else
                    ...linked.map((c) => _ChecklistTile(checklist: c)),
                ],
              ),
              const SizedBox(height: 80),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () async {
              final title = await _promptForTitle(context, title: 'New checklist');
              if (title == null) return;
              final created = await ref.read(checklistsControllerProvider.notifier).createChecklist(
                    title: title,
                    type: ChecklistType.independent,
                  );
              if (context.mounted) context.push('${AppRoutes.checklist}/${created.id}');
            },
            icon: const Icon(Icons.add),
            label: const Text('New checklist'),
          ),
        );
      },
    );
  }

  Future<String?> _promptForTitle(BuildContext context, {required String title}) async {
    final c = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: c,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Title',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(c.text.trim()),
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }
}

class _ChecklistTile extends ConsumerWidget {
  const _ChecklistTile({required this.checklist});
  final Checklist checklist;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(checklistsControllerProvider).valueOrNull;
    final items = state?.itemsFor(checklist.id) ?? const [];
    final done = items.where((i) => i.isCompleted).length;

    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(checklist.title),
      subtitle: Text(items.isEmpty ? 'No items' : '$done/${items.length} completed'),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.push('${AppRoutes.checklist}/${checklist.id}'),
    );
  }
}

