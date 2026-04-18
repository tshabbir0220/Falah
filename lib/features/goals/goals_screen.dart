import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../shared/models/goal.dart';
import 'goals_controller.dart';

class GoalsScreen extends ConsumerWidget {
  const GoalsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncGoals = ref.watch(goalsControllerProvider);
    final c = ref.read(goalsControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Goals'),
        actions: [
          asyncGoals.maybeWhen(
            data: (goals) => TextButton.icon(
              onPressed: goals.length >= 5
                  ? null
                  : () => _openEditor(context, c, c.newGoal()),
              icon: const Icon(Icons.add),
              label: const Text('Add'),
            ),
            orElse: () => const SizedBox.shrink(),
          ),
        ],
      ),
      body: asyncGoals.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, st) => Center(child: Text('Failed to load goals: $e')),
        data: (goals) {
          if (goals.isEmpty) {
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Keep it simple: 5 goals max.',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Example: “Lose 8 kg” with a deadline date.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () => _openEditor(context, c, c.newGoal()),
                    icon: const Icon(Icons.add),
                    label: const Text('Add your first goal'),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: goals.length,
            itemBuilder: (context, i) {
              final g = goals[i];
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  title: Text(g.statement.isEmpty ? 'Untitled goal' : g.statement),
                  subtitle: Text('Deadline: ${DateFormat('d MMM yyyy').format(g.deadline)}'),
                  trailing: IconButton(
                    onPressed: () => c.remove(g.id),
                    icon: const Icon(Icons.delete_outline),
                    tooltip: 'Delete',
                  ),
                  onTap: () => _openEditor(context, c, g),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

Future<void> _openEditor(BuildContext context, GoalsController c, Goal goal) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _GoalEditor(goal: goal, controller: c),
  );
}

class _GoalEditor extends StatefulWidget {
  const _GoalEditor({required this.goal, required this.controller});

  final Goal goal;
  final GoalsController controller;

  @override
  State<_GoalEditor> createState() => _GoalEditorState();
}

class _GoalEditorState extends State<_GoalEditor> {
  late Goal _g = widget.goal;
  final _statement = TextEditingController();

  @override
  void initState() {
    super.initState();
    _statement.text = _g.statement;
  }

  @override
  void dispose() {
    _statement.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(left: 16, right: 16, bottom: bottom + 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Goal', style: Theme.of(context).textTheme.titleMedium),
              ),
              TextButton.icon(
                onPressed: () async {
                  await widget.controller.remove(_g.id);
                  if (context.mounted) Navigator.of(context).pop();
                },
                icon: const Icon(Icons.delete_outline),
                label: const Text('Delete'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _statement,
            decoration: const InputDecoration(
              labelText: 'Statement',
              border: OutlineInputBorder(),
            ),
            onChanged: (v) => setState(() => _g = _g.copyWith(statement: v)),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: _g.deadline,
                firstDate: DateTime(2020),
                lastDate: DateTime(2035),
              );
              if (picked != null) setState(() => _g = _g.copyWith(deadline: picked));
            },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Deadline'),
                Text(DateFormat('d MMM yyyy').format(_g.deadline)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () async {
                final s = _statement.text.trim();
                if (s.isEmpty) return;
                await widget.controller.upsert(_g.copyWith(statement: s));
                if (context.mounted) Navigator.of(context).pop();
              },
              child: const Text('Save'),
            ),
          ),
        ],
      ),
    );
  }
}

