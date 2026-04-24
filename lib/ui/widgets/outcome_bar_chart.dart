import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../models/audit_model.dart';
import '../../core/theme.dart';

class OutcomeBarChart extends StatelessWidget {
  final Map<String, MetricResult> metricsResults;
  const OutcomeBarChart({super.key, required this.metricsResults});

  // Known metric suffixes to parse attribute prefix from keys like "gender_demographicParity"
  static const _metricSuffixes = [
    'demographicParity', 'disparateImpact', 'statisticalParity',
    'equalizedOdds', 'individualFairness',
  ];

  /// Normalize a metric value to 0-100 scale where 100 = best
  double _normalize(String suffix, double value) {
    switch (suffix) {
      case 'disparateImpact':   return (value * 100).clamp(0, 100);       // 1.0 = 100
      case 'individualFairness': return (value * 100).clamp(0, 100);       // 1.0 = 100
      default:                   return ((1 - (value / 0.5)) * 100).clamp(0, 100); // gap → lower better
    }
  }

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

  @override
  Widget build(BuildContext context) {
    final grouped = _groupByAttribute();
    if (grouped.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: AppTheme.cardSurface, borderRadius: BorderRadius.circular(14)),
        child: const Text('Chart will appear after audit completes', style: TextStyle(color: AppTheme.textSecondary)),
      );
    }

    final attrs = grouped.keys.toList();
    final metricLabels = ['Dem. Parity', 'Disp. Impact', 'Stat. Parity', 'Eq. Odds', 'Ind. Fair.'];
    final barColors = [
      const Color(0xFF4FC3F7),
      const Color(0xFF00C896),
      const Color(0xFFFFB347),
      const Color(0xFFFF7043),
      const Color(0xFFAB47BC),
    ];

    final groups = <BarChartGroupData>[];
    for (int i = 0; i < attrs.length; i++) {
      final attrMetrics = grouped[attrs[i]]!;
      final rods = <BarChartRodData>[];
      for (int m = 0; m < _metricSuffixes.length; m++) {
        final suffix = _metricSuffixes[m];
        final mr = attrMetrics[suffix];
        final val = mr != null ? _normalize(suffix, mr.value) : 0.0;
        rods.add(BarChartRodData(
          toY: val,
          color: barColors[m],
          width: 10,
          borderRadius: BorderRadius.circular(3),
        ));
      }
      groups.add(BarChartGroupData(x: i, barRods: rods, barsSpace: 3));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Legend
        Wrap(spacing: 12, runSpacing: 6, children: List.generate(_metricSuffixes.length, (i) => Row(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 10, height: 10, decoration: BoxDecoration(color: barColors[i], borderRadius: BorderRadius.circular(2))),
          const SizedBox(width: 4),
          Text(metricLabels[i], style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
        ]))),
        const SizedBox(height: 16),
        SizedBox(
          height: 240,
          child: BarChart(BarChartData(
            barGroups: groups,
            gridData: FlGridData(
              show: true,
              horizontalInterval: 20,
              getDrawingHorizontalLine: (_) => FlLine(color: Colors.white10, strokeWidth: 1),
              drawVerticalLine: false,
            ),
            borderData: FlBorderData(show: false),
            titlesData: FlTitlesData(
              leftTitles: AxisTitles(sideTitles: SideTitles(
                showTitles: true, reservedSize: 32,
                getTitlesWidget: (v, _) => Text('${v.toInt()}', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 10)),
              )),
              bottomTitles: AxisTitles(sideTitles: SideTitles(
                showTitles: true, reservedSize: 28,
                getTitlesWidget: (v, _) {
                  final idx = v.toInt();
                  if (idx < 0 || idx >= attrs.length) return const SizedBox();
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(attrs[idx], style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11), overflow: TextOverflow.ellipsis),
                  );
                },
              )),
              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            ),
            maxY: 100,
            minY: 0,
            barTouchData: BarTouchData(
              touchTooltipData: BarTouchTooltipData(
                tooltipRoundedRadius: 8,
                getTooltipItem: (group, groupIndex, rod, rodIndex) => BarTooltipItem(
                  '${metricLabels[rodIndex]}\n${rod.toY.toStringAsFixed(1)}/100',
                  const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          )),
        ),
        const SizedBox(height: 8),
        const Center(child: Text('Higher = More Fair (all metrics normalized to 0-100 scale)', style: TextStyle(color: AppTheme.textSecondary, fontSize: 11))),
      ],
    );
  }
}
