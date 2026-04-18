import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../widgets/app_shell.dart';
import 'app_routes.dart';
import '../../features/ai/ai_planner_screen.dart';
import '../../features/calendar/calendar_screen.dart';
import '../../features/dhikr/dhikr_screen.dart';
import '../../features/goals/goals_screen.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/prayer/prayer_screen.dart';
import '../../features/quran/quran_screen.dart';
import '../../features/routine/routine_screen.dart';
import '../../features/checklists/checklist_detail_screen.dart';
import '../../features/shared/checklist_screen.dart';
import '../../features/shared/dashboard_screen.dart';
import '../../features/shared/more_screen.dart';

GoRouter buildRouter({required bool showOnboarding}) {
  return GoRouter(
    initialLocation: showOnboarding ? AppRoutes.onboarding : AppRoutes.dashboard,
    routes: [
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) => AppShell(child: child),
        routes: [
          GoRoute(
            path: AppRoutes.dashboard,
            pageBuilder: (context, state) =>
                _fade(state.pageKey, const DashboardScreen()),
          ),
          GoRoute(
            path: AppRoutes.calendar,
            pageBuilder: (context, state) =>
                _fade(state.pageKey, const CalendarScreen()),
          ),
          GoRoute(
            path: AppRoutes.checklist,
            pageBuilder: (context, state) => _fade(state.pageKey, const ChecklistScreen()),
            routes: [
              GoRoute(
                path: ':id',
                pageBuilder: (context, state) {
                  final id = state.pathParameters['id']!;
                  return _fade(state.pageKey, ChecklistDetailScreen(checklistId: id));
                },
              ),
            ],
          ),
          GoRoute(
            path: AppRoutes.prayer,
            pageBuilder: (context, state) =>
                _fade(state.pageKey, const PrayerScreen()),
          ),
          GoRoute(
            path: AppRoutes.more,
            pageBuilder: (context, state) =>
                _fade(state.pageKey, const MoreScreen()),
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.goals,
        builder: (context, state) => const GoalsScreen(),
      ),
      GoRoute(
        path: AppRoutes.routine,
        builder: (context, state) => const RoutineScreen(),
      ),
      GoRoute(
        path: AppRoutes.quran,
        builder: (context, state) => const QuranScreen(),
      ),
      GoRoute(
        path: AppRoutes.dhikr,
        builder: (context, state) => const DhikrScreen(),
      ),
      GoRoute(
        path: AppRoutes.aiPlanner,
        builder: (context, state) => const AiPlannerScreen(),
      ),
    ],
  );
}

Page<void> _fade(LocalKey key, Widget child) {
  return CustomTransitionPage<void>(
    key: key,
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return FadeTransition(opacity: animation, child: child);
    },
  );
}

