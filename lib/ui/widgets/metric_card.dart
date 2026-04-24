import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../models/audit_model.dart';

class MetricCard extends StatelessWidget {
  final String name;
  final MetricResult metric;

  const MetricCard({super.key, required this.name, required this.metric});

  @override
  Widget build(BuildContext context) {
    final color = metric.passed ? AppTheme.accentGreen : AppTheme.accentRed;
    final progress = metric.name.contains('Disparate')
        ? metric.value.clamp(0.0, 1.0)
        : metric.name.contains('Individual')
            ? metric.value.clamp(0.0, 1.0)
            : (1 - (metric.value / (metric.threshold * 5)).clamp(0.0, 1.0));

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: color.withOpacity(0.3),
          width: metric.passed ? 1 : 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(metric.name,
                    style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.w600,
                        fontSize: 13)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      metric.passed ? Icons.check_circle_rounded : Icons.cancel_rounded,
                      color: color,
                      size: 12,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      metric.passed ? 'PASS' : 'FAIL',
                      style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(metric.value.toStringAsFixed(3),
                  style: TextStyle(color: color, fontSize: 22, fontWeight: FontWeight.w800)),
              Tooltip(
                message: _tooltipText(metric.name),
                child: const Icon(Icons.info_outline_rounded, color: AppTheme.textSecondary, size: 16),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text('Threshold: ${metric.name.contains("Disparate") ? ">=" : "<"}${metric.threshold}',
              style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress.clamp(0.0, 1.0),
              backgroundColor: AppTheme.cardBorder,
              valueColor: AlwaysStoppedAnimation(color),
              minHeight: 6,
            ),
          ),
        ],
      ),
    );
  }

  String _tooltipText(String name) {
    if (name.contains('Demographic')) return 'Measures if different groups receive positive outcomes at equal rates. Gap < 0.1 required.';
    if (name.contains('Disparate')) return 'The 4/5 rule: minority positive rate / majority positive rate ≥ 0.8.';
    if (name.contains('Statistical')) return 'Difference in positive outcome rates between best and worst groups. < 0.1 required.';
    if (name.contains('Equalized')) return 'Compares True Positive Rates across groups. Equal opportunity for all groups.';
    if (name.contains('Individual')) return 'Similar individuals should receive similar outcomes. Measured via nearest-neighbor consistency.';
    return '';
  }
}
