import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../models/audit_model.dart';

class BiasFlagCard extends StatelessWidget {
  final BiasFlag flag;
  const BiasFlagCard({super.key, required this.flag});

  Color get _severityColor {
    switch (flag.severity.toUpperCase()) {
      case 'HIGH':   return AppTheme.accentRed;
      case 'MEDIUM': return AppTheme.accentOrange;
      default:       return AppTheme.accentBlue;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _severityColor.withOpacity(0.3), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _severityColor.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(flag.severity, style: TextStyle(color: _severityColor, fontWeight: FontWeight.w700, fontSize: 11)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(flag.attribute,
                    style: const TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w700, fontSize: 15)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.primaryBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text('${flag.disparity.toStringAsFixed(1)}% disparity',
                    style: TextStyle(color: _severityColor, fontWeight: FontWeight.w600, fontSize: 11)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.group_rounded, color: AppTheme.textSecondary, size: 14),
              const SizedBox(width: 6),
              Text('Affected: ', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
              Text(flag.affectedGroup, style: TextStyle(color: _severityColor, fontWeight: FontWeight.w600, fontSize: 12)),
            ],
          ),
          const SizedBox(height: 10),
          Text(flag.description, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13, height: 1.5)),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.accentGreen.withOpacity(0.05),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.accentGreen.withOpacity(0.2)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.lightbulb_rounded, color: AppTheme.accentGreen, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(flag.recommendation,
                      style: const TextStyle(color: AppTheme.textPrimary, fontSize: 12, height: 1.5)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
