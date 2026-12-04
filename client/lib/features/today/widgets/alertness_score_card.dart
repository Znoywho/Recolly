import 'dart:math' as math;

import 'package:client/data/data.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../widgets/widgets.dart';
import '../today_format.dart';

/// Card state from O1, plus the trend when today's biorhythm [points] are known.
AlertnessSnapshot alertnessSnapshotOf(
  HomeOverview overview, {
  List<BiorhythmPoint> points = const [],
  DateTime? now,
}) {
  final score = overview.now.alertnessScore;
  if (score == null) return const AlertnessUnavailable();
  final peak = overview.nextPeakWindow;
  final at = now ?? DateTime.now();
  return AlertnessReady(
    score: score,
    goldenWindowLabel: peak == null ? null : TodayFormat.goldenHint(peak, at),
    isAsleep: overview.now.asleep,
    trend: TodayFormat.alertnessTrend(points, at),
  );
}

sealed class AlertnessSnapshot {
  const AlertnessSnapshot();
}

final class AlertnessLoading extends AlertnessSnapshot {
  const AlertnessLoading();
}

final class AlertnessFailed extends AlertnessSnapshot {
  const AlertnessFailed(this.message);

  final String message;
}

final class AlertnessUnavailable extends AlertnessSnapshot {
  const AlertnessUnavailable();
}

final class AlertnessReady extends AlertnessSnapshot {
  const AlertnessReady({
    required this.score,
    this.goldenWindowLabel,
    this.isAsleep = false,
    this.trend,
  });

  final int score;

  /// When the next golden hours are, e.g. "Giờ vàng 7:00 sáng mai".
  final String? goldenWindowLabel;
  final bool isAsleep;
  final AlertnessTrend? trend;
}

class AlertnessScoreCard extends StatelessWidget {
  const AlertnessScoreCard({
    super.key,
    required this.snapshot,
    this.onRetry,
    this.onTap,
  });

  final AlertnessSnapshot snapshot;
  final VoidCallback? onRetry;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final card = _buildCard();
    final onTap = this.onTap;
    if (onTap == null) return card;
    return Semantics(
      button: true,
      hint: 'Xem nhịp sinh học hôm nay',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: card,
      ),
    );
  }

  Widget _buildCard() {
    return BrutalCard(
      color: AppColors.teal,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Tỉnh táo · ước tính', style: AppTypography.label),
          const SizedBox(height: AppSpacing.sm),
          switch (snapshot) {
            AlertnessLoading() => const _LoadingContent(),
            AlertnessFailed(:final message) => _FailedContent(
              message: message,
              onRetry: onRetry,
            ),
            AlertnessUnavailable() => const _UnavailableContent(),
            final AlertnessReady ready => _ReadyContent(snapshot: ready),
          },
        ],
      ),
    );
  }
}

class _LoadingContent extends StatelessWidget {
  const _LoadingContent();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        SizedBox.square(
          dimension: 22,
          child: CircularProgressIndicator(strokeWidth: 3),
        ),
        SizedBox(width: AppSpacing.sm),
        Text('Đang tải dữ liệu…', style: AppTypography.body),
      ],
    );
  }
}

class _FailedContent extends StatelessWidget {
  const _FailedContent({required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.error_outline_rounded),
            const SizedBox(width: AppSpacing.xs),
            Expanded(child: Text(message, style: AppTypography.body)),
          ],
        ),
        if (onRetry != null) ...[
          const SizedBox(height: AppSpacing.md),
          BrutalButton(
            label: 'Thử lại',
            icon: Icons.refresh_rounded,
            color: AppColors.white,
            expanded: false,
            onPressed: onRetry,
          ),
        ],
      ],
    );
  }
}

class _UnavailableContent extends StatelessWidget {
  const _UnavailableContent();

  @override
  Widget build(BuildContext context) {
    return const Text(
      'Chưa có điểm tỉnh táo. Hoàn tất hồ sơ giấc ngủ để Recolly tính nhịp sinh học của bạn.',
      style: AppTypography.body,
    );
  }
}

class _ReadyContent extends StatelessWidget {
  const _ReadyContent({required this.snapshot});

  final AlertnessReady snapshot;

  // Status colours always come with the band's words, never alone
  static Color levelColor(AlertnessLevel level) => switch (level) {
    AlertnessLevel.high => AppColors.green,
    AlertnessLevel.ok => AppColors.yellow,
    AlertnessLevel.low => AppColors.coral,
  };

  @override
  Widget build(BuildContext context) {
    final level = TodayFormat.alertnessLevel(snapshot.score);
    final golden = snapshot.goldenWindowLabel;
    final trend = snapshot.trend;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: _ScoreRing(score: snapshot.score, color: levelColor(level)),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          snapshot.isAsleep ? 'Đang giờ ngủ' : '${level.title} · ${level.hint}',
          style: AppTypography.label,
        ),
        if (trend != null && !snapshot.isAsleep) ...[
          const SizedBox(height: AppSpacing.xs),
          _TrendChip(trend: trend),
        ],
        if (golden != null) ...[
          const SizedBox(height: AppSpacing.xxs),
          _IconLine(icon: Icons.wb_sunny_outlined, text: golden),
        ],
      ],
    );
  }
}

/// Where alertness goes next hour, as a pill: arrow icon + words, coloured
/// by direction (the words keep it readable without the colour).
class _TrendChip extends StatelessWidget {
  const _TrendChip({required this.trend});

  final AlertnessTrend trend;

  @override
  Widget build(BuildContext context) {
    // Material icons: the app font has no arrow glyphs
    final (icon, color) = switch (trend) {
      AlertnessTrend.rising => (Icons.trending_up_rounded, AppColors.green),
      AlertnessTrend.steady => (Icons.trending_flat_rounded, AppColors.white),
      AlertnessTrend.falling => (Icons.trending_down_rounded, AppColors.coral),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: AppTheme.brutalBox(
        color: color,
        borderRadius: AppRadii.pillAll,
        hasShadow: false,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppColors.ink),
          const SizedBox(width: 4),
          Text(trend.label, style: AppTypography.label.copyWith(fontSize: 12)),
        ],
      ),
    );
  }
}

/// Small icon + caption on one line, wrapping the text when it is long.
class _IconLine extends StatelessWidget {
  const _IconLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 14),
        const SizedBox(width: AppSpacing.xxs),
        Expanded(child: Text(text, style: AppTypography.caption)),
      ],
    );
  }
}

/// Score ring: white track, status-coloured arc for score/100, ink outlines.
class _ScoreRing extends StatelessWidget {
  const _ScoreRing({required this.score, required this.color});

  final int score;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 88,
      child: CustomPaint(
        painter: _RingPainter(
          fraction: score.clamp(0, 100) / 100,
          color: color,
          track: AppColors.white,
          ink: AppColors.ink,
        ),
        child: Center(
          child: Text(
            '$score%',
            style: AppTypography.title.copyWith(fontSize: 24),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.fraction,
    required this.color,
    required this.track,
    required this.ink,
  });

  static const double _width = 12;

  final double fraction;
  final Color color;
  final Color track;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - _width / 2 - 1;
    final band = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _width;
    canvas.drawCircle(center, radius, band..color = track);
    // Arc from 12 o'clock, clockwise: sweep = 2π · score/100
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * fraction,
      false,
      band..color = color,
    );
    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = ink;
    canvas.drawCircle(center, radius + _width / 2, outline);
    canvas.drawCircle(center, radius - _width / 2, outline);
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.fraction != fraction || old.color != color || old.track != track;
}
