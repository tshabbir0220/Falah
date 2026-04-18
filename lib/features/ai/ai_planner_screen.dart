import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import 'ai_planner_service.dart';

class AiPlannerScreen extends ConsumerStatefulWidget {
  const AiPlannerScreen({super.key});

  @override
  ConsumerState<AiPlannerScreen> createState() => _AiPlannerScreenState();
}

class _AiPlannerScreenState extends ConsumerState<AiPlannerScreen> {
  AiMode _mode = AiMode.dailyPlanning;
  final _context = TextEditingController();
  String? _result;
  bool _loading = false;

  @override
  void dispose() {
    _context.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final svc = AiPlannerService(AppConfig.fromEnv());

    return Scaffold(
      appBar: AppBar(title: const Text('AI Planner')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SegmentedButton<AiMode>(
            segments: const [
              ButtonSegment(value: AiMode.dailyPlanning, label: Text('Daily')),
              ButtonSegment(value: AiMode.nightReview, label: Text('Review')),
              ButtonSegment(value: AiMode.priorityAdjustment, label: Text('Adjust')),
            ],
            selected: {_mode},
            onSelectionChanged: (v) => setState(() => _mode = v.first),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _context,
            minLines: 5,
            maxLines: 10,
            decoration: const InputDecoration(
              labelText: 'Context (short)',
              hintText:
                  'Goals + any constraints + what happened today.\nExample:\n- Goal: Lose 8kg by Aug 1\n- Today: busy 3pm–6pm\n- Keep deen first',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _loading
                ? null
                : () async {
                    setState(() => _loading = true);
                    try {
                      final text = await svc.run(mode: _mode, context: _context.text.trim());
                      if (!mounted) return;
                      setState(() => _result = text);
                    } finally {
                      if (mounted) setState(() => _loading = false);
                    }
                  },
            icon: _loading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.auto_awesome),
            label: const Text('Generate'),
          ),
          const SizedBox(height: 12),
          if (_result != null)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.25),
                border: Border.all(
                  color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.6),
                ),
              ),
              child: SelectableText(_result!),
            ),
        ],
      ),
    );
  }
}

