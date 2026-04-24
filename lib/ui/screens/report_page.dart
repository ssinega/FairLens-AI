import 'dart:convert';
import 'dart:html' as html;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../../core/theme.dart';
import '../../core/constants.dart';
import '../../services/backend_service.dart';
import '../../services/pdf_service.dart';
import '../../models/audit_model.dart';
import '../widgets/sidebar.dart';
import '../widgets/score_gauge.dart';
import '../widgets/credit_score_card.dart';
import '../widgets/outcome_bar_chart.dart';
import '../widgets/bias_heatmap.dart';

class ReportPage extends StatefulWidget {
  final String auditId;
  const ReportPage({super.key, required this.auditId});
  @override
  State<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends State<ReportPage> {
  bool _applyingFix = false;
  Map<String, dynamic>? _fixResult;
  int _processingStep = 0;

  static const _steps = [
    '📊 Parsing dataset...',
    '🔍 Computing fairness metrics...',
    '🤖 Consulting Gemini AI...',
    '📝 Generating report...',
  ];

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) { WidgetsBinding.instance.addPostFrameCallback((_) => context.go('/')); return const SizedBox.shrink(); }
    final isWide = MediaQuery.of(context).size.width > 900;

    return Scaffold(
      backgroundColor: AppTheme.primaryBg,
      body: Row(
        children: [
          if (isWide) const AppSidebar(currentRoute: '/past-reports'),
          Expanded(
            child: StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance.collection(AppConstants.colAudits).doc(widget.auditId).snapshots(),
              builder: (context, snap) {
                if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: AppTheme.accentGreen));
                if (!snap.data!.exists) return _notFound(context);

                final audit = AuditModel.fromFirestore(snap.data!);
                if (audit.userId != user.uid) return _notFound(context);

                if (audit.status == 'processing') return _ProcessingView(step: _processingStep, steps: _steps);
                if (audit.status == 'failed') return _FailedView(onRetry: () => context.go('/new-audit'));

                return _ReportContent(
                  audit: audit,
                  applyingFix: _applyingFix,
                  fixResult: _fixResult,
                  onApplyFix: () => _applyFix(audit),
                  onExportPdf: () => _exportPdf(audit),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _applyFix(AuditModel audit) async {
    setState(() => _applyingFix = true);
    try {
      final result = await context.read<BackendService>().applyFix(
        auditId: audit.id, userId: audit.userId,
      );
      if (mounted) setState(() { _fixResult = result; _applyingFix = false; });
    } catch (e) {
      if (mounted) {
        setState(() => _applyingFix = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$e'), backgroundColor: AppTheme.accentRed),
        );
      }
    }
  }

  Future<void> _exportPdf(AuditModel audit) async {
    try {
      await PdfService.exportReport(audit);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('PDF export failed: $e'), backgroundColor: AppTheme.accentRed),
        );
      }
    }
  }

  Widget _notFound(BuildContext context) => Center(
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      const Text('Audit not found', style: TextStyle(color: AppTheme.textPrimary, fontSize: 20)),
      const SizedBox(height: 16),
      ElevatedButton(onPressed: () => context.go('/dashboard'), child: const Text('Go to Dashboard')),
    ]),
  );
}

class _ProcessingView extends StatefulWidget {
  final int step;
  final List<String> steps;
  const _ProcessingView({required this.step, required this.steps});
  @override
  State<_ProcessingView> createState() => _ProcessingViewState();
}

class _ProcessingViewState extends State<_ProcessingView> {
  int _step = 0;
  @override
  void initState() {
    super.initState();
    _cycle();
  }
  void _cycle() {
    Future.delayed(const Duration(seconds: 3), () {
      if (!mounted) return;
      setState(() => _step = (_step + 1) % widget.steps.length);
      _cycle();
    });
  }
  @override
  Widget build(BuildContext context) {
    return Center(child: Padding(
      padding: const EdgeInsets.all(40),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const SizedBox(width: 60, height: 60, child: CircularProgressIndicator(color: AppTheme.accentGreen, strokeWidth: 3)),
        const SizedBox(height: 32),
        const Text('Analyzing your dataset...', style: TextStyle(color: AppTheme.textPrimary, fontSize: 22, fontWeight: FontWeight.w700)),
        const SizedBox(height: 16),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 400),
          child: Text(widget.steps[_step], key: ValueKey(_step),
              style: const TextStyle(color: AppTheme.accentGreen, fontSize: 15)),
        ),
        const SizedBox(height: 32),
        ...List.generate(widget.steps.length, (i) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(i < _step ? Icons.check_circle_rounded : i == _step ? Icons.radio_button_checked_rounded : Icons.radio_button_unchecked_rounded,
                color: i <= _step ? AppTheme.accentGreen : AppTheme.textSecondary, size: 18),
            const SizedBox(width: 10),
            Text(widget.steps[i], style: TextStyle(color: i <= _step ? AppTheme.textPrimary : AppTheme.textSecondary, fontSize: 13)),
          ]),
        )),
      ]),
    ));
  }
}

class _FailedView extends StatelessWidget {
  final VoidCallback onRetry;
  const _FailedView({required this.onRetry});
  @override
  Widget build(BuildContext context) => Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
    const Icon(Icons.error_outline_rounded, color: AppTheme.accentRed, size: 60),
    const SizedBox(height: 16),
    const Text('Analysis Failed', style: TextStyle(color: AppTheme.textPrimary, fontSize: 22, fontWeight: FontWeight.w700)),
    const SizedBox(height: 8),
    const Text('The backend could not analyze your dataset.', style: TextStyle(color: AppTheme.textSecondary, fontSize: 14)),
    const SizedBox(height: 24),
    ElevatedButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh_rounded), label: const Text('Try Again')),
  ]));
}

class _ReportContent extends StatelessWidget {
  final AuditModel audit;
  final bool applyingFix;
  final Map<String, dynamic>? fixResult;
  final VoidCallback onApplyFix;
  final VoidCallback onExportPdf;

  const _ReportContent({required this.audit, required this.applyingFix, required this.fixResult, required this.onApplyFix, required this.onExportPdf});

  void _downloadFixedCsv(String base64Csv) {
    final bytes = base64Decode(base64Csv);
    final blob = html.Blob([bytes], 'text/csv');
    final url = html.Url.createObjectUrlFromBlob(blob);
    html.AnchorElement(href: url)
      ..setAttribute('download', 'fairlens_fixed_dataset.csv')
      ..click();
    html.Url.revokeObjectUrl(url);
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      // Header bar
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppTheme.cardBorder))),
        child: Row(children: [
          const BackButton(),
          const SizedBox(width: 8),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(audit.datasetName, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.w700)),
            Text('${audit.industryIcon} ${audit.industryLabel} • ${audit.createdAt != null ? DateFormat("MMM dd, yyyy").format(audit.createdAt!) : ""}',
                style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
          ])),
          ElevatedButton.icon(onPressed: onExportPdf, icon: const Icon(Icons.picture_as_pdf_rounded, size: 16), label: const Text('Export PDF')),
        ]),
      ),
      Expanded(child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // A — Score + Credit
          Wrap(spacing: 24, runSpacing: 24, children: [
            ScoreGauge(score: audit.fairnessScore ?? 0, grade: audit.grade),
            SizedBox(width: 340, child: CreditScoreCard(audit: audit)),
          ]),
          const SizedBox(height: 32),

          // B — Risk badge
          _riskBadge(),
          const SizedBox(height: 32),

          // C — Gemini Explanation
          if (audit.geminiExplanation != null) ...[
            _sectionTitle('AI Explanation'),
            _explanationCard(audit.geminiExplanation!),
            const SizedBox(height: 32),
          ],

          // D — Metrics
          _sectionTitle('Fairness Metrics'),
          _MetricsGrid(audit: audit),
          const SizedBox(height: 32),

          // D2 — Bar Chart
          if (audit.metricsResults != null && audit.metricsResults!.isNotEmpty) ...[
            _sectionTitle('Metric Scores by Attribute'),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: AppTheme.cardSurface, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppTheme.cardBorder)),
              child: OutcomeBarChart(metricsResults: audit.metricsResults!),
            ),
            const SizedBox(height: 32),
          ],

          // D3 — Heatmap
          if (audit.metricsResults != null && audit.metricsResults!.isNotEmpty) ...[
            _sectionTitle('Bias Severity Heatmap'),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: AppTheme.cardSurface, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppTheme.cardBorder)),
              child: BiasHeatmap(metricsResults: audit.metricsResults!),
            ),
            const SizedBox(height: 32),
          ],

          // E — Bias Flags
          _sectionTitle('Bias Flags'),
          if (audit.biasFlags == null || audit.biasFlags!.isEmpty)
            _emptyCard('✅ No bias flags detected in this dataset.')
          else
            ...audit.biasFlags!.map((f) => _BiasFlagCard(flag: f)),
          const SizedBox(height: 32),

          // F — Remediation
          _sectionTitle('Bias Remediation'),
          if (audit.remediationStrategies != null)
            ...audit.remediationStrategies!.map((s) => _StrategyCard(strategy: s)),
          const SizedBox(height: 16),
          _RemediationButton(audit: audit, applyingFix: applyingFix, fixResult: fixResult,
              onApplyFix: onApplyFix, onDownload: _downloadFixedCsv),
          const SizedBox(height: 32),

          // G — Smart Recs
          if (audit.smartRecommendations != null && audit.smartRecommendations!.isNotEmpty) ...[
            _sectionTitle('Smart Recommendations'),
            ...audit.smartRecommendations!.asMap().entries.map((e) => _RecCard(rec: e.value, index: e.key)),
            const SizedBox(height: 32),
          ],

          // H — Benchmark
          if (audit.benchmarkComparison != null) ...[
            _sectionTitle('Global Benchmark'),
            _BenchmarkCard(benchmark: audit.benchmarkComparison!),
            const SizedBox(height: 32),
          ],

          // I — Feature importance
          if (audit.featureImportance != null && audit.featureImportance!.isNotEmpty) ...[
            _sectionTitle('Feature Importance'),
            _FeatureImportanceCard(importance: audit.featureImportance!),
            const SizedBox(height: 32),
          ],
        ]),
      )),
    ]);
  }

  Widget _sectionTitle(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Text(t, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 18, fontWeight: FontWeight.w700)),
  );

  Widget _riskBadge() {
    final risk = audit.riskLevel ?? 'UNKNOWN';
    final color = risk == 'LOW' ? const Color(0xFF00C896) : risk == 'MEDIUM' ? const Color(0xFFFFB347) : const Color(0xFFFF4C4C);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(12), border: Border.all(color: color.withOpacity(0.4))),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(risk == 'LOW' ? Icons.check_circle_rounded : risk == 'MEDIUM' ? Icons.warning_rounded : Icons.dangerous_rounded, color: color, size: 18),
        const SizedBox(width: 8),
        Text('$risk RISK', style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 14)),
      ]),
    );
  }

  Widget _explanationCard(String text) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(color: AppTheme.cardSurface, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppTheme.cardBorder)),
    child: Text(text, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 14, height: 1.6)),
  );

  Widget _emptyCard(String text) => Container(
    padding: const EdgeInsets.all(20),
    margin: const EdgeInsets.only(bottom: 16),
    decoration: BoxDecoration(color: AppTheme.cardSurface, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppTheme.cardBorder)),
    child: Text(text, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 14)),
  );
}

class _MetricsGrid extends StatelessWidget {
  final AuditModel audit;
  const _MetricsGrid({required this.audit});

  static const _metricNames = {
    'demographicParity': 'Demographic Parity',
    'disparateImpact': 'Disparate Impact',
    'statisticalParity': 'Statistical Parity',
    'equalizedOdds': 'Equalized Odds',
    'individualFairness': 'Individual Fairness',
  };

  @override
  Widget build(BuildContext context) {
    if (audit.metricsResults == null || audit.metricsResults!.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: AppTheme.cardSurface, borderRadius: BorderRadius.circular(14)),
        child: const Text('Chart will appear after audit completes', style: TextStyle(color: AppTheme.textSecondary)),
      );
    }
    return Wrap(spacing: 12, runSpacing: 12,
      children: audit.metricsResults!.entries.map((e) {
        final label = _metricNames[e.key] ?? e.key;
        final passed = e.value.passed;
        final val = e.value.value;
        final color = passed ? const Color(0xFF00C896) : const Color(0xFFFF4C4C);
        final tooltips = {
          'demographicParity':  'Demographic Parity: measures the difference in positive outcome rates between groups.\nThreshold: < 0.1 gap between any two groups.\nLower = more fair.',
          'disparateImpact':    'Disparate Impact Ratio (4/5ths rule): ratio of lowest to highest group outcome rate.\nThreshold: ≥ 0.8.\nHigher = more fair.',
          'statisticalParity':  'Statistical Parity Difference: difference in positive outcome rates between groups.\nThreshold: < 0.1.\nLower = more fair.',
          'equalizedOdds':      'Equalized Odds: difference in True Positive Rates (TPR) between groups.\nThreshold: < 0.1 TPR gap.\nLower = more fair.',
          'individualFairness': 'Individual Fairness: similar individuals should receive similar outcomes.\nMeasured using K-nearest neighbor consistency.\nThreshold: > 80%. Higher = more fair.',
        };
        // Match tooltip by key suffix
        String? tip;
        for (final k in tooltips.keys) {
          if (e.key.endsWith(k)) { tip = tooltips[k]; break; }
        }
        return Tooltip(
          message: tip ?? label,
          preferBelow: false,
          child: Container(
            width: 200,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: AppTheme.cardSurface, borderRadius: BorderRadius.circular(14), border: Border.all(color: color.withOpacity(0.3))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(passed ? Icons.check_circle_rounded : Icons.cancel_rounded, color: color, size: 18),
                const SizedBox(width: 6),
                const Icon(Icons.help_outline_rounded, color: AppTheme.textSecondary, size: 14),
              ]),
              const SizedBox(height: 8),
              Text(label, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 12, fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              Text(val.toStringAsFixed(3), style: TextStyle(color: color, fontSize: 22, fontWeight: FontWeight.w800)),
              Text('Threshold: ${e.value.threshold}', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 9)),
              Text(passed ? 'PASSED' : 'FAILED', style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w700)),
            ]),
          ),
        );
      }).toList(),
    );
  }
}

class _BiasFlagCard extends StatelessWidget {
  final BiasFlag flag;
  const _BiasFlagCard({required this.flag});
  @override
  Widget build(BuildContext context) {
    final color = flag.severity == 'HIGH' ? const Color(0xFFFF4C4C) : flag.severity == 'MEDIUM' ? const Color(0xFFFFB347) : const Color(0xFF4FC3F7);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppTheme.cardSurface, borderRadius: BorderRadius.circular(14), border: Border.all(color: color.withOpacity(0.3))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(6)),
            child: Text(flag.severity, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w700))),
          const SizedBox(width: 8),
          Text(flag.attribute, style: const TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w700)),
          const Spacer(),
          Text('${(flag.disparity * 100).toStringAsFixed(1)}% disparity', style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
        ]),
        const SizedBox(height: 8),
        Text(flag.description, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13, height: 1.4)),
        const SizedBox(height: 6),
        Text('💡 ${flag.recommendation}', style: const TextStyle(color: AppTheme.accentGreen, fontSize: 12, height: 1.4)),
      ]),
    );
  }
}

class _StrategyCard extends StatelessWidget {
  final RemediationStrategy strategy;
  const _StrategyCard({required this.strategy});
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: AppTheme.cardSurface, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppTheme.cardBorder)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        const Icon(Icons.build_rounded, color: AppTheme.accentGreen, size: 16),
        const SizedBox(width: 8),
        Expanded(child: Text(strategy.title, style: const TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w700, fontSize: 14))),
        Text(strategy.expectedImprovement, style: const TextStyle(color: AppTheme.accentGreen, fontSize: 12, fontWeight: FontWeight.w700)),
      ]),
      const SizedBox(height: 6),
      Text(strategy.description, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13, height: 1.4)),
    ]),
  );
}

class _RemediationButton extends StatelessWidget {
  final AuditModel audit;
  final bool applyingFix;
  final Map<String, dynamic>? fixResult;
  final VoidCallback onApplyFix;
  final void Function(String) onDownload;
  const _RemediationButton({required this.audit, required this.applyingFix, required this.fixResult, required this.onApplyFix, required this.onDownload});

  @override
  Widget build(BuildContext context) {
    if (fixResult != null) {
      final imp = ((fixResult!['improvement'] ?? 0) as num).toStringAsFixed(1);
      final credImp = fixResult!['creditImprovement'] ?? 0;
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: const Color(0xFF00C896).withOpacity(0.1), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFF00C896).withOpacity(0.4))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Row(children: [
            Icon(Icons.check_circle_rounded, color: Color(0xFF00C896)),
            SizedBox(width: 8),
            Text('Fix Applied Successfully!', style: TextStyle(color: Color(0xFF00C896), fontWeight: FontWeight.w700, fontSize: 16)),
          ]),
          const SizedBox(height: 12),
          Text('Score improved by +$imp points', style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14)),
          Text('Credit Score improved by +$credImp points', style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14)),
          const SizedBox(height: 16),
          if (fixResult!['fixedCsvBase64'] != null)
            ElevatedButton.icon(
              onPressed: () => onDownload(fixResult!['fixedCsvBase64'] as String),
              icon: const Icon(Icons.download_rounded, size: 16),
              label: const Text('Download Fixed Dataset'),
            ),
        ]),
      );
    }
    return ElevatedButton.icon(
      onPressed: applyingFix ? null : onApplyFix,
      icon: applyingFix
          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
          : const Icon(Icons.auto_fix_high_rounded),
      label: Text(applyingFix ? 'Applying Fix...' : 'Apply Suggested Fix'),
      style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16)),
    );
  }
}

class _RecCard extends StatelessWidget {
  final SmartRecommendation rec;
  final int index;
  const _RecCard({required this.rec, required this.index});
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: AppTheme.cardSurface, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppTheme.cardBorder)),
    child: Row(children: [
      Container(width: 32, height: 32, decoration: BoxDecoration(color: AppTheme.accentGreen.withOpacity(0.15), shape: BoxShape.circle),
        child: Center(child: Text('${index + 1}', style: const TextStyle(color: AppTheme.accentGreen, fontWeight: FontWeight.w800, fontSize: 13)))),
      const SizedBox(width: 14),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(rec.feature, style: const TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w700, fontSize: 13)),
        Text(rec.action, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12, height: 1.4)),
        Text(rec.expectedImpact, style: const TextStyle(color: AppTheme.accentGreen, fontSize: 11)),
      ])),
    ]),
  );
}

class _BenchmarkCard extends StatelessWidget {
  final BenchmarkComparison benchmark;
  const _BenchmarkCard({required this.benchmark});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(color: AppTheme.cardSurface, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppTheme.cardBorder)),
    child: Column(children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        _BenchStat('Your Score', benchmark.userScore.toStringAsFixed(1), AppTheme.accentGreen),
        _BenchStat('Global Avg', benchmark.globalAverage.toStringAsFixed(1), const Color(0xFF4FC3F7)),
        _BenchStat('Percentile', '${benchmark.percentileRank.toStringAsFixed(0)}%', const Color(0xFFFFB347)),
      ]),
      const SizedBox(height: 14),
      Text(benchmark.message, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13, height: 1.4), textAlign: TextAlign.center),
    ]),
  );
}

class _BenchStat extends StatelessWidget {
  final String label, value;
  final Color color;
  const _BenchStat(this.label, this.value, this.color);
  @override
  Widget build(BuildContext context) => Column(children: [
    Text(value, style: TextStyle(color: color, fontSize: 28, fontWeight: FontWeight.w800)),
    Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
  ]);
}

class _FeatureImportanceCard extends StatelessWidget {
  final Map<String, double> importance;
  const _FeatureImportanceCard({required this.importance});
  @override
  Widget build(BuildContext context) {
    final sorted = importance.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final max = sorted.isNotEmpty ? sorted.first.value : 1.0;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: AppTheme.cardSurface, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppTheme.cardBorder)),
      child: Column(
        children: sorted.take(8).map((e) {
          final pct = max > 0 ? (e.value / max).clamp(0.0, 1.0) : 0.0;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(children: [
              SizedBox(width: 120, child: Text(e.key, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12), overflow: TextOverflow.ellipsis)),
              const SizedBox(width: 12),
              Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(
                value: pct, backgroundColor: Colors.white10,
                valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.accentGreen), minHeight: 8,
              ))),
              const SizedBox(width: 10),
              Text(e.value.toStringAsFixed(3), style: const TextStyle(color: AppTheme.accentGreen, fontSize: 11, fontWeight: FontWeight.w600)),
            ]),
          );
        }).toList(),
      ),
    );
  }
}
