import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';
import '../../services/firestore_service.dart';
import '../widgets/sidebar.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) { WidgetsBinding.instance.addPostFrameCallback((_) => context.go('/')); return const SizedBox.shrink(); }
    final isWide = MediaQuery.of(context).size.width > 900;

    return Scaffold(
      backgroundColor: AppTheme.primaryBg,
      body: Row(children: [
        if (isWide) const AppSidebar(currentRoute: '/settings'),
        Expanded(child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Settings', style: TextStyle(color: AppTheme.textPrimary, fontSize: 24, fontWeight: FontWeight.w700)),
            const SizedBox(height: 32),

            // Profile card
            _ProfileCard(user: user),
            const SizedBox(height: 24),

            // Audit count
            _AuditCountCard(uid: user.uid),
            const SizedBox(height: 24),

            // Plan
            _PlanCard(),
            const SizedBox(height: 32),

            // Sign out
            SizedBox(width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(foregroundColor: AppTheme.accentRed, side: const BorderSide(color: AppTheme.accentRed), padding: const EdgeInsets.symmetric(vertical: 14)),
                onPressed: () async {
                  await FirebaseAuth.instance.signOut();
                  if (context.mounted) context.go('/');
                },
                icon: const Icon(Icons.logout_rounded),
                label: const Text('Sign Out', style: TextStyle(fontWeight: FontWeight.w700)),
              )),
          ]),
        )),
      ]),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  final User user;
  const _ProfileCard({required this.user});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(color: AppTheme.cardSurface, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppTheme.cardBorder)),
    child: Row(children: [
      CircleAvatar(
        radius: 36,
        backgroundImage: user.photoURL != null ? NetworkImage(user.photoURL!) : null,
        backgroundColor: AppTheme.accentGreen.withOpacity(0.2),
        child: user.photoURL == null ? const Icon(Icons.person_rounded, color: AppTheme.accentGreen, size: 36) : null,
      ),
      const SizedBox(width: 20),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(user.displayName ?? 'User', style: const TextStyle(color: AppTheme.textPrimary, fontSize: 20, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text(user.email ?? '', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 14)),
        const SizedBox(height: 8),
        Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(color: AppTheme.accentGreen.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
          child: const Text('Free Plan', style: TextStyle(color: AppTheme.accentGreen, fontSize: 11, fontWeight: FontWeight.w700))),
      ])),
    ]),
  );
}

class _AuditCountCard extends StatelessWidget {
  final String uid;
  const _AuditCountCard({required this.uid});
  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: context.read<FirestoreService>().getUser(uid),
      builder: (context, snap) {
        final count = snap.data?.auditCount ?? 0;
        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: AppTheme.cardSurface, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppTheme.cardBorder)),
          child: Row(children: [
            const Icon(Icons.assessment_rounded, color: AppTheme.accentBlue, size: 32),
            const SizedBox(width: 16),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('$count', style: const TextStyle(color: AppTheme.accentBlue, fontSize: 32, fontWeight: FontWeight.w800)),
              const Text('Total Audits Completed', style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
            ]),
          ]),
        );
      },
    );
  }
}

class _PlanCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(color: AppTheme.cardSurface, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppTheme.cardBorder)),
    child: Row(children: [
      const Icon(Icons.star_rounded, color: Color(0xFFFFB347), size: 28),
      const SizedBox(width: 14),
      const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Free Plan', style: TextStyle(color: AppTheme.textPrimary, fontSize: 15, fontWeight: FontWeight.w700)),
        Text('Unlimited audits • Google Gemini AI • All fairness metrics', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12, height: 1.4)),
      ])),
    ]),
  );
}
