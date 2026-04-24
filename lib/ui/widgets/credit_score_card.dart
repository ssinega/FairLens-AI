import 'package:flutter/material.dart';
import '../../models/audit_model.dart';

class CreditScoreCard extends StatefulWidget {
  final AuditModel audit;
  const CreditScoreCard({super.key, required this.audit});

  @override
  State<CreditScoreCard> createState() => _CreditScoreCardState();
}

class _CreditScoreCardState extends State<CreditScoreCard> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  static const _minScore = 300.0;
  static const _maxScore = 900.0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500));
    final target = (widget.audit.fairnessCreditScore ?? 300).toDouble();
    _animation = Tween<double>(begin: _minScore, end: target)
        .animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Color _scoreColor(double s) {
    if (s >= 800) return const Color(0xFF00C896);
    if (s >= 700) return const Color(0xFF4FC3F7);
    if (s >= 600) return const Color(0xFFFFB347);
    return const Color(0xFFFF4C4C);
  }

  String _classificationLabel(double s) {
    if (s >= 800) return 'Excellent';
    if (s >= 700) return 'Good';
    if (s >= 600) return 'Risky';
    return 'High Bias Risk';
  }

  @override
  Widget build(BuildContext context) {
    final score = widget.audit.fairnessCreditScore ?? 300;
    final percentile = widget.audit.percentileRank;
    final color = _scoreColor(score.toDouble());
    final label = _classificationLabel(score.toDouble());
    final progress = ((score - _minScore) / (_maxScore - _minScore)).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF0D1117),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color.withOpacity(0.08), const Color(0xFF0D1117)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.credit_score_rounded, color: Colors.white54, size: 18),
            const SizedBox(width: 8),
            const Text('Fairness Credit Score',
                style: TextStyle(color: Colors.white54, fontSize: 13, fontWeight: FontWeight.w600)),
          ]),
          const SizedBox(height: 20),

          // Animated score number
          AnimatedBuilder(
            animation: _animation,
            builder: (_, __) => Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  _animation.value.toInt().toString(),
                  style: TextStyle(
                    color: color,
                    fontSize: 64,
                    fontWeight: FontWeight.w800,
                    height: 1,
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.only(bottom: 10, left: 6),
                  child: Text('/900', style: TextStyle(color: Colors.white38, fontSize: 18)),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: color.withOpacity(0.4)),
                  ),
                  child: Text(label,
                      style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 13)),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: AnimatedBuilder(
              animation: _animation,
              builder: (_, __) {
                final animProgress = ((_animation.value - _minScore) / (_maxScore - _minScore)).clamp(0.0, 1.0);
                return Stack(children: [
                  Container(height: 10, width: double.infinity, color: Colors.white10),
                  FractionallySizedBox(
                    widthFactor: animProgress,
                    child: Container(
                      height: 10,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: [
                          const Color(0xFFFF4C4C),
                          const Color(0xFFFFB347),
                          const Color(0xFF4FC3F7),
                          const Color(0xFF00C896),
                        ]),
                      ),
                    ),
                  ),
                ]);
              },
            ),
          ),

          const SizedBox(height: 8),

          // Scale labels
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('300', style: TextStyle(color: Colors.white38, fontSize: 10)),
              Text('600', style: TextStyle(color: Colors.white38, fontSize: 10)),
              Text('700', style: TextStyle(color: Colors.white38, fontSize: 10)),
              Text('900', style: TextStyle(color: Colors.white38, fontSize: 10)),
            ],
          ),

          const SizedBox(height: 20),

          // Percentile
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(children: [
              Icon(Icons.emoji_events_rounded, color: color, size: 18),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  percentile != null
                      ? 'Your AI is safer than ${percentile.toStringAsFixed(0)}% of systems globally'
                      : 'Calculating global percentile...',
                  style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.4),
                ),
              ),
            ]),
          ),
        ],
      ),
    );
  }
}



