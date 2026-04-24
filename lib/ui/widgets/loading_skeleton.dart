import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import '../../core/theme.dart';

class LoadingSkeleton extends StatelessWidget {
  final double height;
  final double? width;
  final double borderRadius;

  const LoadingSkeleton({
    super.key,
    required this.height,
    this.width,
    this.borderRadius = 8,
  });

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: AppTheme.cardSurface,
      highlightColor: AppTheme.cardBorder,
      child: Container(
        height: height,
        width: width,
        decoration: BoxDecoration(
          color: AppTheme.cardSurface,
          borderRadius: BorderRadius.circular(borderRadius),
        ),
      ),
    );
  }
}

class AuditCardSkeleton extends StatelessWidget {
  const AuditCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.cardBorder),
      ),
      child: Shimmer.fromColors(
        baseColor: AppTheme.cardSurface,
        highlightColor: AppTheme.overlayDark,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(width: 36, height: 36, decoration: BoxDecoration(color: Colors.white12, borderRadius: BorderRadius.circular(8))),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Container(height: 14, width: 160, decoration: BoxDecoration(color: Colors.white12, borderRadius: BorderRadius.circular(4))),
                  const SizedBox(height: 6),
                  Container(height: 10, width: 100, decoration: BoxDecoration(color: Colors.white12, borderRadius: BorderRadius.circular(4))),
                ])),
                Container(width: 48, height: 48, decoration: BoxDecoration(color: Colors.white12, shape: BoxShape.circle)),
              ],
            ),
            const SizedBox(height: 12),
            Container(height: 10, decoration: BoxDecoration(color: Colors.white12, borderRadius: BorderRadius.circular(4))),
          ],
        ),
      ),
    );
  }
}
