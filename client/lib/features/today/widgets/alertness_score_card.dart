import 'package:client/data/data.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../widgets/widgets.dart';
import '../today_format.dart';
import 'metric_tile_parts.dart';

/// Card state from O1, plus today's curve and trend when the biorhythm
/// [points] are known.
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
    curve: points,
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
    this.curve = const [],
  });

  final int score;

  /// When the next golden hours are, e.g. "Giờ vàng 7:00 sáng mai".
  final String? goldenWindowLabel;
  final bool isAsleep;
  final AlertnessTrend? trend;

  /// Today's biorhythm samples, drawn as the mini chart.
  final List<BiorhythmPoint> curve;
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
          const TileHeader(icon: Icons.bolt_rounded, label: 'Tỉnh táo'),
          const SizedBox(height: AppSpacing.xs),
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
    return Row(
      children: [
        const SizedBox.square(
          dimension: 22,
          child: CircularProgressIndicator(strokeWidth: 3),
        ),
        const SizedBox(width: AppSpacing.sm),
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
    return Text(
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

  // Material icons: the app font has no arrow glyphs
  static IconData trendIcon(AlertnessTrend trend) => switch (trend) {
    AlertnessTrend.rising => Icons.trending_up_rounded,
    AlertnessTrend.steady => Icons.trending_flat_rounded,
    AlertnessTrend.falling => Icons.trending_down_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final level = TodayFormat.alertnessLevel(snapshot.score);
    final golden = snapshot.goldenWindowLabel;
    final trend = snapshot.trend;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TileValue(
          value: '${snapshot.score}%',
          status: snapshot.isAsleep ? 'Đang ngủ' : level.title,
          statusColor: levelColor(level),
        ),
        Text('${level.hint} · ước tính', style: tileCaption),
        const SizedBox(height: AppSpacing.sm),
        if (snapshot.curve.any((p) => p.alertnessScore != null)) ...[
          _DayCurve(points: snapshot.curve, fill: levelColor(level)),
          const SizedBox(height: AppSpacing.xs),
        ],
        if (trend != null && !snapshot.isAsleep)
          IconLine(icon: trendIcon(trend), text: 'Giờ tới: ${trend.label}'),
        if (golden != null)
          IconLine(icon: Icons.wb_sunny_outlined, text: golden),
      ],
    );
  }
}

/// Today's alertness from 0h to 24h: a line over a soft area, gaps while
/// asleep, and a dot at now.
class _DayCurve extends StatelessWidget {
  const _DayCurve({required this.points, required this.fill});

  final List<BiorhythmPoint> points;
  final Color fill;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Đường tỉnh táo trong ngày',
      excludeSemantics: true,
      child: SizedBox(
        height: 44,
        width: double.infinity,
        child: CustomPaint(
          painter: _CurvePainter(
            points: points,
            now: DateTime.now(),
            fill: fill,
            // The tile's text colour, so the line reads in dark mode too
            ink: DefaultTextStyle.of(context).style.color ?? AppColors.ink,
            dotFill: fill,
          ),
        ),
      ),
    );
  }
}

class _CurvePainter extends CustomPainter {
  _CurvePainter({
    required this.points,
    required this.now,
    required this.fill,
    required this.ink,
    required this.dotFill,
  });

  final List<BiorhythmPoint> points;
  final DateTime now;
  final Color fill;
  final Color ink;
  final Color dotFill;

  @override
  void paint(Canvas canvas, Size size) {
    final day = DateTime(now.year, now.month, now.day);
    // x = minutes since midnight / 1440 · width, y = (1 − score/100) · height
    Offset at(DateTime t, int score) => Offset(
      t.difference(day).inMinutes / 1440 * size.width,
      (1 - score / 100) * size.height,
    );
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeJoin = StrokeJoin.round
      ..color = ink;
    final area = Paint()..color = fill.withValues(alpha: 0.6);

    // One path per awake stretch; a null score (asleep) breaks the line
    var run = <Offset>[];
    void flush() {
      if (run.length > 1) {
        final path = Path()..addPolygon(run, false);
        final shade = Path.from(path)
          ..lineTo(run.last.dx, size.height)
          ..lineTo(run.first.dx, size.height)
          ..close();
        canvas.drawPath(shade, area);
        canvas.drawPath(path, line);
      }
      run = [];
    }

    for (final p in points) {
      final t = p.time.toLocal();
      final score = p.alertnessScore;
      if (score == null ||
          t.isBefore(day) ||
          !t.isBefore(day.add(const Duration(days: 1)))) {
        flush();
        continue;
      }
      run.add(at(t, score));
    }
    flush();

    canvas.drawLine(
      Offset(0, size.height),
      Offset(size.width, size.height),
      line..strokeWidth = 1.5,
    );

    // Now: the sample nearest to the current time
    final awake = points.where((p) => p.alertnessScore != null).toList();
    if (awake.isEmpty) return;
    final nearest = awake.reduce(
      (a, b) =>
          a.time.difference(now).abs() <= b.time.difference(now).abs() ? a : b,
    );
    if (nearest.time.difference(now).abs() > const Duration(minutes: 30)) {
      return;
    }
    final dot = at(now, nearest.alertnessScore!);
    canvas.drawCircle(dot, 5, Paint()..color = dotFill);
    canvas.drawCircle(dot, 5, line..strokeWidth = 2);
  }

  @override
  bool shouldRepaint(_CurvePainter old) =>
      old.points != points || old.now != now || old.fill != fill;
}
