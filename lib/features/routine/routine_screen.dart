import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/models/routine_item.dart';
import 'routine_controller.dart';

class RoutineScreen extends ConsumerWidget {
  const RoutineScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncItems = ref.watch(routineControllerProvider);
    final c = ref.read(routineControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Morning routine')),
      body: asyncItems.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, st) => Center(child: Text('Failed to load routine: $e')),
        data: (items) {
          return ReorderableListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            onReorder: (oldIndex, newIndex) => c.reorder(oldIndex, newIndex),
            itemBuilder: (context, i) {
              final it = items[i];
              return Padding(
                key: ValueKey(it.id),
                padding: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: const Icon(Icons.drag_handle),
                  title: Text(it.title),
                  trailing: IconButton(
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () => _editItem(context, c, it),
                  ),
                  onTap: () => _editItem(context, c, it),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

Future<void> _editItem(
  BuildContext context,
  RoutineController c,
  RoutineItem item,
) async {
  final controller = TextEditingController(text: item.title);
  try {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) {
        final bottom = MediaQuery.viewInsetsOf(context).bottom;
        return Padding(
          padding: EdgeInsets.only(left: 16, right: 16, bottom: bottom + 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Routine step',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                controller: controller,
                decoration: const InputDecoration(
                  labelText: 'Title',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () async {
                    await c.updateTitle(item.id, controller.text);
                    if (context.mounted) Navigator.of(context).pop();
                  },
                  child: const Text('Save'),
                ),
              ),
            ],
          ),
        );
      },
    );
  } finally {
    controller.dispose();
  }
}

