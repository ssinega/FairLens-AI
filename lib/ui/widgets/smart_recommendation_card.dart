import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../models/audit_model.dart';

class SmartRecommendationCard extends StatelessWidget {
  final SmartRecommendation rec;
  final int index;
  const SmartRecommendationCard({super.key, required this.rec, required this.index});

  static const _priorities = ['HIGH', 'HIGH', 'MEDIUM'];
  static const _priorityColors = [AppTheme.accentRed, AppTheme.accentRed, AppTheme.accentOrange];

  @override
  Widget build(BuildContext context) {
    final priority = index < _priorities.length ? _priorities[index] : 'MEDIUM';
    final color = index < _priorityColors.length ? _priorityColors[index] : AppTheme.accentOrange;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(priority, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 10)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(rec.feature,
                    style: const TextStyle(color: AppTheme.accentBlue, fontWeight: FontWeight.w700, fontSize: 14)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(rec.action, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13, height: 1.5)),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.accentGreen.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.trending_up_rounded, color: AppTheme.accentGreen, size: 14),
                const SizedBox(width: 6),
                Text(rec.expectedImpact,
                    style: const TextStyle(color: AppTheme.accentGreen, fontWeight: FontWeight.w600, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class BenchmarkCard extends StatelessWidget {
  final double userScore;
  final double globalAverage;
  final double percentileRank;
  final String message;

  const BenchmarkCard({
    super.key,
    required this.userScore,
    required this.globalAverage,
    required this.percentileRank,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    final isAboveAverage = userScore >= globalAverage;
    final barColor = isAboveAverage ? AppTheme.accentGreen : AppTheme.accentOrange;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.cardSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.leaderboard_rounded, color: AppTheme.accentBlue, size: 20),
              const SizedBox(width: 8),
              const Text('Global Benchmark', style: TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w700, fontSize: 16)),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Your Score', style: TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
                    const SizedBox(height: 4),
                    Text(userScore.toInt().toString(),
                        style: TextStyle(color: barColor, fontSize: 28, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: (userScore / 100).clamp(0.0, 1.0),
                        backgroundColor: AppTheme.cardBorder,
                        valueColor: AlwaysStoppedAnimation(barColor),
                        minHeight: 8,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Global Avg', style: TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
                    const SizedBox(height: 4),
                    Text(globalAverage.toInt().toString(),
                        style: const TextStyle(color: AppTheme.textSecondary, fontSize: 28, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: (globalAverage / 100).clamp(0.0, 1.0),
                        backgroundColor: AppTheme.cardBorder,
                        valueColor: const AlwaysStoppedAnimation(AppTheme.textSecondary),
                        minHeight: 8,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: barColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(isAboveAverage ? Icons.emoji_events_rounded : Icons.warning_amber_rounded,
                    color: barColor, size: 18),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(message,
                      style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13, height: 1.4)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
