import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shimmer/shimmer.dart';
import 'package:intl/intl.dart';
import '../../core/theme.dart';
import '../../services/firestore_service.dart';
import '../../models/audit_model.dart';
import '../widgets/sidebar.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.uid.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => context.go('/'));
      return const SizedBox.shrink();
    }
    final uid = user.uid;
    final fs = context.read<FirestoreService>();
    final isWide = MediaQuery.of(context).size.width > 900;

    return Scaffold(
      backgroundColor: AppTheme.primaryBg,
      body: Row(
        children: [
          if (isWide) const AppSidebar(currentRoute: '/dashboard'),
          Expanded(
            child: Column(
              children: [
                _DashboardHeader(user: user),
                Expanded(
                  child: StreamBuilder<List<AuditModel>>(
                    stream: fs.streamUserAudits(uid),
                    builder: (context, snap) {
                      if (snap.connectionState == ConnectionState.waiting) {
                        return _LoadingState();
                      }
                      final audits = snap.data ?? [];
                      return SingleChildScrollView(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _StatsRow(audits: audits),
                            const SizedBox(height: 32),
                            Row(
                              children: [
                                const Text('Recent Audits',
                                    style: TextStyle(color: AppTheme.textPrimary, fontSize: 18, fontWeight: FontWeight.w700)),
                                const Spacer(),
                                if (audits.isNotEmpty)
                                  TextButton(
                                    onPressed: () => context.go('/past-reports'),
                                    child: const Text('View All →', style: TextStyle(color: AppTheme.accentGreen)),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            if (audits.isEmpty)
                              _EmptyState()
                            else
                              ...audits.take(5).map((a) => _AuditRow(audit: a)),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardHeader extends StatelessWidget {
  final User user;
  const _DashboardHeader({required this.user});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppTheme.cardBorder))),
      child: Row(
        children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Welcome back, ${user.displayName?.split(' ').first ?? 'User'}! 👋',
                style: const TextStyle(color: AppTheme.textPrimary, fontSize: 20, fontWeight: FontWeight.w700)),
            const Text("Here's your AI governance overview",
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
          ]),
          const Spacer(),
          ElevatedButton.icon(
            onPressed: () => context.go('/new-audit'),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('New Audit'),
          ),
        ],
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  final List<AuditModel> audits;
  const _StatsRow({required this.audits});

  @override
  Widget build(BuildContext context) {
    final completed = audits.where((a) => a.status == 'complete').toList();
    final totalAudits = audits.length;
    final avgScore = completed.isEmpty
        ? 0.0
        : completed.map((a) => a.fairnessScore ?? 0.0).reduce((a, b) => a + b) / completed.length;
    final highRisk = completed.where((a) => a.riskLevel == 'HIGH').length;
    final latestCredit = completed.isNotEmpty ? (completed.first.fairnessCreditScore ?? 0) : 0;

    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: [
        _StatCard(label: 'Total Audits', value: '$totalAudits', icon: Icons.assessment_rounded, color: AppTheme.accentBlue),
        _StatCard(label: 'Avg Score', value: avgScore.toStringAsFixed(1), icon: Icons.speed_rounded, color: AppTheme.accentGreen),
        _StatCard(label: 'High Risk', value: '$highRisk', icon: Icons.warning_amber_rounded, color: const Color(0xFFFF4C4C)),
        _StatCard(label: 'Credit Score', value: '$latestCredit', icon: Icons.credit_score_rounded, color: const Color(0xFFFFB347)),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color color;
  const _StatCard({required this.label, required this.value, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 170,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.cardBorder),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(height: 12),
        Text(value, style: TextStyle(color: color, fontSize: 28, fontWeight: FontWeight.w800)),
        Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
      ]),
    );
  }
}

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 60),
        child: Column(
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppTheme.accentGreen.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(Icons.remove_red_eye_rounded, color: AppTheme.accentGreen, size: 36),
            ),
            const SizedBox(height: 20),
            const Text('No audits yet', style: TextStyle(color: AppTheme.textPrimary, fontSize: 20, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            const Text('Run your first fairness audit to get started.',
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 14)),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => context.go('/new-audit'),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Run your first audit'),
            ),
          ],
        ),
      ),
    );
  }
}

class _AuditRow extends StatelessWidget {
  final AuditModel audit;
  const _AuditRow({required this.audit});

  @override
  Widget build(BuildContext context) {
    final score = audit.fairnessScore;
    final scoreColor = score == null
        ? AppTheme.textSecondary
        : score >= 80
            ? const Color(0xFF00C896)
            : score >= 60
                ? const Color(0xFFFFB347)
                : const Color(0xFFFF4C4C);

    final riskColor = audit.riskLevel == 'HIGH'
        ? const Color(0xFFFF4C4C)
        : audit.riskLevel == 'MEDIUM'
            ? const Color(0xFFFFB347)
            : const Color(0xFF00C896);

    return GestureDetector(
      onTap: () => context.go('/report/${audit.id}'),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.cardSurface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.cardBorder),
        ),
        child: Row(
          children: [
            Text(audit.industryIcon, style: const TextStyle(fontSize: 24)),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(audit.datasetName,
                    style: const TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w600, fontSize: 14)),
                Text(
                  audit.createdAt != null
                      ? DateFormat('MMM dd, yyyy').format(audit.createdAt!)
                      : '—',
                  style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                ),
              ]),
            ),
            if (audit.status == 'processing')
              const SizedBox(
                width: 16, height: 16,
                child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.accentGreen),
              )
            else
              Text(
                score != null ? score.toStringAsFixed(1) : '—',
                style: TextStyle(color: scoreColor, fontWeight: FontWeight.w800, fontSize: 18),
              ),
            const SizedBox(width: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: riskColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: riskColor.withOpacity(0.4)),
              ),
              child: Text(
                audit.status == 'processing' ? 'PROCESSING' : (audit.riskLevel ?? audit.status.toUpperCase()),
                style: TextStyle(color: riskColor, fontSize: 10, fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: 12),
            const Icon(Icons.chevron_right_rounded, color: AppTheme.textSecondary),
          ],
        ),
      ),
    );
  }
}

class _LoadingState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Shimmer.fromColors(
        baseColor: AppTheme.cardSurface,
        highlightColor: AppTheme.overlayDark,
        child: Column(children: [
          Wrap(spacing: 16, runSpacing: 16,
              children: List.generate(4, (_) => Container(
                width: 170, height: 90,
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
              ))),
          const SizedBox(height: 32),
          ...List.generate(3, (_) => Container(
            margin: const EdgeInsets.only(bottom: 12), height: 72,
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
          )),
        ]),
      ),
    );
  }
}
