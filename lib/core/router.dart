import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../ui/screens/splash_screen.dart';
import '../ui/screens/landing_page.dart';
import '../ui/screens/dashboard_page.dart';
import '../ui/screens/new_audit_page.dart';
import '../ui/screens/report_page.dart';
import '../ui/screens/past_reports_page.dart';
import '../ui/screens/ai_assistant_page.dart';
import '../ui/screens/realtime_monitor_page.dart';
import '../ui/screens/enterprise_page.dart';
import '../ui/screens/settings_page.dart';

class AppRouter {
  // ─── Listenable that refreshes the router on auth state changes ───────────
  static final _authStateListenable = _FirebaseAuthListenable();

  static final GoRouter router = GoRouter(
    initialLocation: '/splash',
    refreshListenable: _authStateListenable,   // ← key fix: re-runs redirect when auth changes
    redirect: (context, state) {
      final user = FirebaseAuth.instance.currentUser;
      final isAuthenticated = user != null;
      final location = state.matchedLocation;

      // Always allow splash to handle itself
      if (location == '/splash') return null;

      // If on landing page and already authed → go to dashboard
      if (isAuthenticated && location == '/') return '/dashboard';

      // If trying to access protected page without auth → go to landing
      final isProtected = location != '/' && location != '/splash';
      if (!isAuthenticated && isProtected) return '/';

      return null;
    },
    routes: [
      GoRoute(path: '/splash',          builder: (_, __) => const SplashScreen()),
      GoRoute(path: '/',                builder: (_, __) => const LandingPage()),
      GoRoute(path: '/dashboard',       builder: (_, __) => const DashboardPage()),
      GoRoute(path: '/new-audit',       builder: (_, __) => const NewAuditPage()),
      GoRoute(path: '/report/:auditId', builder: (_, state) => ReportPage(auditId: state.pathParameters['auditId']!)),
      GoRoute(path: '/past-reports',    builder: (_, __) => const PastReportsPage()),
      GoRoute(path: '/ai-assistant',    builder: (_, __) => const AIAssistantPage()),
      GoRoute(path: '/realtime-monitor',builder: (_, __) => const RealtimeMonitorPage()),
      GoRoute(path: '/enterprise',      builder: (_, __) => const EnterprisePage()),
      GoRoute(path: '/settings',        builder: (_, __) => const SettingsPage()),
    ],
  );
}

/// Bridges Firebase auth state stream to GoRouter's ChangeNotifier refresh
class _FirebaseAuthListenable extends ChangeNotifier {
  _FirebaseAuthListenable() {
    FirebaseAuth.instance.authStateChanges().listen((_) {
      notifyListeners(); // triggers router redirect re-evaluation
    });
  }
}
