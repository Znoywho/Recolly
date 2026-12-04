import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../widgets/widgets.dart';

class TodaySkeleton extends StatelessWidget {
  const TodaySkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Đang tải dữ liệu hôm nay',
      child: const ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Block(width: 220, height: 26),
                      SizedBox(height: AppSpacing.xs),
                      _Block(width: 120, height: 26),
                    ],
                  ),
                ),
                _Block(width: 48, height: 48, isRound: true),
                SizedBox(width: AppSpacing.sm),
                _Block(width: 48, height: 48, isRound: true),
              ],
            ),
            SizedBox(height: AppSpacing.md),
            // Alertness | sleep tiles (same shape: header, value, chart, lines)
            Row(
              children: [
                Expanded(child: _TileBlock()),
                SizedBox(width: AppSpacing.sm),
                Expanded(child: _TileBlock()),
              ],
            ),
            SizedBox(height: AppSpacing.md),
            // Daily message
            BrutalCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Block(width: 140, height: 14),
                  SizedBox(height: AppSpacing.sm),
                  _Block(height: 22),
                  SizedBox(height: AppSpacing.xs),
                  _Block(width: 200, height: 22),
                ],
              ),
            ),
            SizedBox(height: AppSpacing.lg),
            Align(
              alignment: Alignment.centerLeft,
              child: _Block(width: 130, height: 18),
            ),
            SizedBox(height: AppSpacing.md),
            _TimelineRowBlock(),
            _TimelineRowBlock(),
            _TimelineRowBlock(),
            _TimelineRowBlock(),
          ],
        ),
      ),
    );
  }
}

/// Placeholder of one metric tile: header, value, chart, two lines.
class _TileBlock extends StatelessWidget {
  const _TileBlock();

  @override
  Widget build(BuildContext context) {
    return const BrutalCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Block(width: 80, height: 12),
          SizedBox(height: AppSpacing.sm),
          _Block(width: 90, height: 28),
          SizedBox(height: AppSpacing.sm),
          _Block(height: 44),
          SizedBox(height: AppSpacing.sm),
          _Block(height: 12),
        ],
      ),
    );
  }
}

class _TimelineRowBlock extends StatelessWidget {
  const _TimelineRowBlock();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        children: [
          _Block(width: 40, height: 12),
          SizedBox(width: AppSpacing.md),
          Expanded(child: _Block(height: 40)),
        ],
      ),
    );
  }
}

class _Block extends StatelessWidget {
  const _Block({this.width, required this.height, this.isRound = false});

  final double? width;
  final double height;
  final bool isRound;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width ?? double.infinity,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.skeleton,
        borderRadius: BorderRadius.circular(isRound ? height / 2 : 8),
      ),
    );
  }
}
