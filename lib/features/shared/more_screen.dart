import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/routing/app_routes.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('More')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _Item(
            title: 'Goals (5 max)',
            icon: Icons.flag_outlined,
            onTap: () => context.push(AppRoutes.goals),
          ),
          _Item(
            title: 'Morning routine (4 steps)',
            icon: Icons.wb_sunny_outlined,
            onTap: () => context.push(AppRoutes.routine),
          ),
          _Item(
            title: 'Quran',
            icon: Icons.menu_book_outlined,
            onTap: () => context.push(AppRoutes.quran),
          ),
          _Item(
            title: 'Dhikr',
            icon: Icons.fingerprint,
            onTap: () => context.push(AppRoutes.dhikr),
          ),
          _Item(
            title: 'AI Planner',
            icon: Icons.auto_awesome,
            onTap: () => context.push(AppRoutes.aiPlanner),
          ),
        ],
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({required this.title, required this.icon, required this.onTap});

  final String title;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(icon),
        title: Text(title),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

