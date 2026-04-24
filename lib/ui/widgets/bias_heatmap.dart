import 'package:flutter/material.dart';
import '../../models/audit_model.dart';
import '../../core/theme.dart';

class BiasHeatmap extends StatelessWidget {
  final Map<String, MetricResult> metricsResults;
  const BiasHeatmap({super.key, required this.metricsResults});

  static const _metricSuffixes = [
    'demographicParity', 'disparateImpact', 'statisticalParity',
    'equalizedOdds', 'individualFairness',
  ];

  static const _metricLabels = [
    'Dem.\nParity', 'Disp.\nImpact', 'Stat.\nParity',
    'Eq.\nOdds', 'Ind.\nFair.',
  ];

  static const _tooltips = [
    'Demographic Parity: equal positive outcome rates across groups. Gap < 0.1 = PASS.',
    'Disparate Impact: ratio of outcome rates ≥ 0.8 (the 4/5ths rule) = PASS.',
    'Statistical Parity Difference: difference in outcome rates < 0.1 = PASS.',
    'Equalized Odds: equal true positive rates across groups. Gap < 0.1 = PASS.',
    'Individual Fairness: similar individuals receive similar outcomes. Score > 80% = PASS.',
  ];

  Map<String, Map<String, MetricResult>> _groupByAttribute() {
    final Map<String, Map<String, MetricResult>> byAttr = {};
    for (final entry in metricsResults.entries) {
      for (final suffix in _metricSuffixes) {
        if (entry.key.endsWith('_$suffix')) {
          final attr = entry.key.substring(0, entry.key.length - suffix.length - 1);
          if (!byAttr.containsKey(attr)) byAttr[attr] = {};
          byAttr[attr]![suffix] = entry.value;
          break;
        }
      }
    }
    return byAttr;
  }

  Color _cellColor(MetricResult mr) => mr.passed
      ? const Color(0xFF00C896).withOpacity(0.25)
      : const Color(0xFFFF4C4C).withOpacity(0.25);

  Color _textColor(MetricResult mr) => mr.passed
      ? const Color(0xFF00C896)
      : const Color(0xFFFF4C4C);

  @override
  Widget build(BuildContext context) {
    final grouped = _groupByAttribute();
    if (grouped.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: AppTheme.cardSurface, borderRadius: BorderRadius.circular(14)),
        child: const Text('Heatmap will appear after audit completes', style: TextStyle(color: AppTheme.textSecondary)),
      );
    }

    final attrs = grouped.keys.toList();
    final cellW = 80.0;
    final cellH = 52.0;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Column headers (metrics)
          Row(children: [
            SizedBox(width: 100), // attribute label space
            ...List.generate(_metricSuffixes.length, (m) => Tooltip(
              message: _tooltips[m],
              preferBelow: false,
              child: Container(
                width: cellW, height: 44,
                alignment: Alignment.center,
                child: Text(_metricLabels[m],
                    style: const TextStyle(color: AppTheme.textSecondary, fontSize: 10, fontWeight: FontWeight.w600),
                    textAlign: TextAlign.center),
              ),
            )),
          ]),

          // Rows (attributes)
          ...List.generate(attrs.length, (a) {
            final attr = attrs[a];
            final attrMetrics = grouped[attr]!;
            return Row(children: [
              // Row header
              SizedBox(
                width: 100,
                child: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Text(attr,
                      style: const TextStyle(color: AppTheme.textPrimary, fontSize: 12, fontWeight: FontWeight.w600),
                      overflow: TextOverflow.ellipsis),
                ),
              ),
              // Metric cells
              ...List.generate(_metricSuffixes.length, (m) {
                final suffix = _metricSuffixes[m];
                final mr = attrMetrics[suffix];
                if (mr == null) return Container(width: cellW, height: cellH, margin: const EdgeInsets.all(2),
                  decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(8)),
                  child: const Center(child: Text('N/A', style: TextStyle(color: AppTheme.textSecondary, fontSize: 10))));

                return Tooltip(
                  message: '${mr.name}\nValue: ${mr.value.toStringAsFixed(4)}\nThreshold: ${mr.threshold}\n${mr.passed ? "✅ PASS" : "❌ FAIL"}',
                  child: Container(
                    width: cellW, height: cellH,
                    margin: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: _cellColor(mr),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: _textColor(mr).withOpacity(0.4)),
                    ),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text(mr.value.toStringAsFixed(3), style: TextStyle(color: _textColor(mr), fontSize: 12, fontWeight: FontWeight.w700)),
                      Text(mr.passed ? 'PASS' : 'FAIL', style: TextStyle(color: _textColor(mr), fontSize: 9, fontWeight: FontWeight.w600)),
                    ]),
                  ),
                );
              }),
            ]);
          }),

          const SizedBox(height: 12),
          // Legend
          Row(children: [
            Container(width: 14, height: 14, decoration: BoxDecoration(color: const Color(0xFF00C896).withOpacity(0.25), borderRadius: BorderRadius.circular(3), border: Border.all(color: const Color(0xFF00C896).withOpacity(0.6)))),
            const SizedBox(width: 6),
            const Text('PASS', style: TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
            const SizedBox(width: 16),
            Container(width: 14, height: 14, decoration: BoxDecoration(color: const Color(0xFFFF4C4C).withOpacity(0.25), borderRadius: BorderRadius.circular(3), border: Border.all(color: const Color(0xFFFF4C4C).withOpacity(0.6)))),
            const SizedBox(width: 6),
            const Text('FAIL', style: TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
            const SizedBox(width: 16),
            const Icon(Icons.info_outline_rounded, size: 13, color: AppTheme.textSecondary),
            const SizedBox(width: 4),
            const Text('Hover cells for details', style: TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
          ]),
        ],
      ),
    );
  }
}
