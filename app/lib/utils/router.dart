import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/medication.dart';
import '../models/visit.dart';
import '../providers/auth_provider.dart';
import '../screens/appointment_form_screen.dart';
import '../screens/appointments_screen.dart';
import '../screens/capture_screen.dart';
import '../screens/coming_soon_screen.dart';
import '../screens/login_screen.dart';
import '../screens/medication_form_screen.dart';
import '../screens/medications_screen.dart';
import '../screens/register_screen.dart';
import '../screens/shell_screen.dart';
import '../screens/today_screen.dart';
import '../screens/visit_detail_screen.dart';
import '../screens/visit_form_screen.dart';
import '../screens/visits_screen.dart';

/// The app's routes and the login redirect.
///
/// The router is created only once (rebuilding it would reset navigation).
final routerProvider = Provider<GoRouter>((ref) {
  final auth = ref.read(authServiceProvider);

  final authChanged = ValueNotifier<String?>(auth.currentUid);
  ref.listen(authStateProvider, (previous, next) {
    authChanged.value = next.value;
  });
  ref.onDispose(authChanged.dispose);

  return GoRouter(
    initialLocation: '/today',
    refreshListenable: authChanged,
    redirect: (context, state) {
      final loggedIn = auth.currentUid != null;
      final location = state.matchedLocation;
      final onLoginPage = location == '/login' || location == '/register';

      if (!loggedIn && !onLoginPage) return '/login';
      if (loggedIn && onLoginPage) return '/today';
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),

      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return ShellScreen(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/today',
                builder: (context, state) => const TodayScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/visits',
                builder: (context, state) => const VisitsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/capture',
                builder: (context, state) => CaptureScreen(
                  kind: state.uri.queryParameters['kind'] ?? 'prescription',
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/medications',
                builder: (context, state) => const MedicationsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/appointments',
                builder: (context, state) => const AppointmentsScreen(),
              ),
            ],
          ),
        ],
      ),

      GoRoute(
        path: '/visits/new',
        builder: (context, state) => const VisitFormScreen(),
      ),
      GoRoute(
        path: '/visits/:id',
        builder: (context, state) {
          return VisitDetailScreen(id: state.pathParameters['id']!);
        },
      ),
      GoRoute(
        path: '/visits/:id/edit',
        builder: (context, state) {
          return VisitFormScreen(id: state.pathParameters['id']);
        },
      ),
      GoRoute(
        path: '/medications/new',
        builder: (context, state) {
          return MedicationFormScreen(prefill: state.extra as Medication?);
        },
      ),
      GoRoute(
        path: '/medications/:id/edit',
        builder: (context, state) {
          return MedicationFormScreen(id: state.pathParameters['id']);
        },
      ),
      GoRoute(
        path: '/appointments/new',
        builder: (context, state) {
          return AppointmentFormScreen(fromVisit: state.extra as Visit?);
        },
      ),
      GoRoute(
        path: '/appointments/:id/edit',
        builder: (context, state) {
          return AppointmentFormScreen(id: state.pathParameters['id']);
        },
      ),

      GoRoute(
        path: '/profile',
        builder: (context, state) => const ComingSoonScreen(
          icon: Icons.person_outline,
          title: 'Profile',
        ),
      ),
      GoRoute(
        path: '/reminders',
        builder: (context, state) => const ComingSoonScreen(
          icon: Icons.notifications_outlined,
          title: 'Reminders',
        ),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const ComingSoonScreen(
          icon: Icons.settings_outlined,
          title: 'Settings',
        ),
      ),
      GoRoute(
        path: '/help',
        builder: (context, state) =>
            const ComingSoonScreen(icon: Icons.help_outline, title: 'Help'),
      ),
      GoRoute(
        path: '/about',
        builder: (context, state) =>
            const ComingSoonScreen(icon: Icons.info_outline, title: 'About'),
      ),
      GoRoute(
        path: '/privacy',
        builder: (context, state) => const ComingSoonScreen(
          icon: Icons.shield_outlined,
          title: 'Privacy policy',
        ),
      ),
    ],
  );
});
