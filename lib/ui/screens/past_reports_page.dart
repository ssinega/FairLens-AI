import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/theme.dart';
import '../../services/firestore_service.dart';
import '../../models/audit_model.dart';
import '../widgets/sidebar.dart';

class PastReportsPage extends StatefulWidget {
  const PastReportsPage({super.key});
  @override
  State<PastReportsPage> createState() => _PastReportsPageState();
}

class _PastReportsPageState extends State<PastReportsPage> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) { WidgetsBinding.instance.addPostFrameCallback((_) => context.go('/')); return const SizedBox.shrink(); }
    final isWide = MediaQuery.of(context).size.width > 900;

    return Scaffold(
      backgroundColor: AppTheme.primaryBg,
      body: Row(children: [
        if (isWide) const AppSidebar(currentRoute: '/past-reports'),
        Expanded(child: Column(children: [
          Container(padding: const EdgeInsets.all(18), decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppTheme.cardBorder))),
            child: Row(children: [
              const Text('Past Reports', style: TextStyle(color: AppTheme.textPrimary, fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(width: 20),
              Expanded(child: TextField(
                onChanged: (v) => setState(() => _search = v.toLowerCase()),
                decoration: const InputDecoration(hintText: 'Search by dataset name...', prefixIcon: Icon(Icons.search_rounded), isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 10)),
              )),
            ])),
          Expanded(child: StreamBuilder<List<AuditModel>>(
            stream: context.read<FirestoreService>().streamUserAudits(user.uid),
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator(color: AppTheme.accentGreen));
              final all = snap.data ?? [];
              final filtered = _search.isEmpty ? all : all.where((a) => a.datasetName.toLowerCase().contains(_search)).toList();
              if (filtered.isEmpty) return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Icon(Icons.history_rounded, color: AppTheme.textSecondary, size: 48),
                const SizedBox(height: 16),
                Text(_search.isEmpty ? 'No reports yet' : 'No results for "$_search"', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 16)),
                if (_search.isEmpty) ...[
                  const SizedBox(height: 12),
                  ElevatedButton(onPressed: () => context.go('/new-audit'), child: const Text('Run First Audit')),
                ],
              ]));
              return ListView.builder(
                padding: const EdgeInsets.all(20),
                itemCount: filtered.length,
                itemBuilder: (_, i) => _ReportRow(audit: filtered[i]),
              );
            },
          )),
        ])),
      ]),
    );
  }
}

class _ReportRow extends StatelessWidget {
  final AuditModel audit;
  const _ReportRow({required this.audit});
  @override
  Widget build(BuildContext context) {
    final score = audit.fairnessScore;
    final scoreColor = score == null ? AppTheme.textSecondary : score >= 80 ? const Color(0xFF00C896) : score >= 60 ? const Color(0xFFFFB347) : const Color(0xFFFF4C4C);
    final riskColor = audit.riskLevel == 'HIGH' ? const Color(0xFFFF4C4C) : audit.riskLevel == 'MEDIUM' ? const Color(0xFFFFB347) : const Color(0xFF00C896);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(color: AppTheme.cardSurface, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppTheme.cardBorder)),
      child: Row(children: [
        Text(audit.industryIcon, style: const TextStyle(fontSize: 22)),
        const SizedBox(width: 16),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(audit.datasetName, style: const TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w600, fontSize: 14)),
          Text(audit.createdAt != null ? DateFormat('MMM dd, yyyy HH:mm').format(audit.createdAt!) : '—',
              style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
        ])),
        const SizedBox(width: 16),
        Text(score != null ? score.toStringAsFixed(1) : '—',
            style: TextStyle(color: scoreColor, fontSize: 18, fontWeight: FontWeight.w800)),
        const SizedBox(width: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(color: riskColor.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
          child: Text(audit.grade ?? audit.status.toUpperCase(), style: TextStyle(color: riskColor, fontSize: 11, fontWeight: FontWeight.w700)),
        ),
        const SizedBox(width: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(color: riskColor.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
          child: Text(audit.riskLevel ?? '—', style: TextStyle(color: riskColor, fontSize: 11, fontWeight: FontWeight.w700)),
        ),
        const SizedBox(width: 12),
        TextButton(onPressed: () => context.go('/report/${audit.id}'), child: const Text('View →')),
      ]),
    );
  }
}
