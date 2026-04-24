import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../services/auth_service.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    // Process Google redirect result (web: populated after signInWithRedirect)
    // This call populates FirebaseAuth.currentUser if returning from Google OAuth
    await context.read<AuthService>().getRedirectResult();

    if (!mounted) return;

    // Router's refreshListenable will handle navigation automatically via authStateChanges.
    // But as a fallback, push directly if auth is established.
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      context.go('/dashboard');
    } else {
      context.go('/');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.primaryBg,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 90, height: 90,
              decoration: BoxDecoration(
                color: AppTheme.accentGreen.withOpacity(0.1),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppTheme.accentGreen.withOpacity(0.5), width: 2),
              ),
              child: const Icon(Icons.remove_red_eye_rounded, color: AppTheme.accentGreen, size: 48),
            ),
            const SizedBox(height: 24),
            const Text('FairLens AI',
                style: TextStyle(color: AppTheme.textPrimary, fontSize: 32, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            const Text('AI That Audits AI for Fairness',
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 16)),
            const SizedBox(height: 48),
            const SizedBox(width: 28, height: 28,
              child: CircularProgressIndicator(color: AppTheme.accentGreen, strokeWidth: 2)),
          ],
        ),
      ),
    );
  }
}
