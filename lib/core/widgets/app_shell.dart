import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../routing/app_routes.dart';

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.child});

  final Widget child;

  int _indexForLocation(String location) {
    if (location.startsWith(AppRoutes.calendar)) return 1;
    if (location.startsWith(AppRoutes.checklist)) return 2;
    if (location.startsWith(AppRoutes.prayer)) return 3;
    if (location.startsWith(AppRoutes.more)) return 4;
    return 0;
  }

  String _locationForIndex(int index) {
    return switch (index) {
      0 => AppRoutes.dashboard,
      1 => AppRoutes.calendar,
      2 => AppRoutes.checklist,
      3 => AppRoutes.prayer,
      _ => AppRoutes.more,
    };
  }

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).uri.toString();
    final index = _indexForLocation(location);

    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) => context.go(_locationForIndex(i)),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            label: 'Calendar',
          ),
          NavigationDestination(
            icon: Icon(Icons.checklist_outlined),
            label: 'Checklist',
          ),
          NavigationDestination(
            icon: Icon(Icons.mosque_outlined),
            label: 'Salah',
          ),
          NavigationDestination(icon: Icon(Icons.grid_view), label: 'More'),
        ],
      ),
    );
  }
}

