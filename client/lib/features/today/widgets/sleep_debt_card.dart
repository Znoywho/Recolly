import 'package:client/data/data.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../widgets/widgets.dart';
import '../today_format.dart';
import 'metric_tile_parts.dart';

/// Last nights' sleep, in the same order as the alertness tile:
/// mean slept + status → need → a bar per night with a target line at
/// 100 % of the need → last night and the debt.
class SleepDebtCard extends StatelessWidget {
  const SleepDebtCard({
    super.key,
    required this.totalDebtMinutes,
    this.nights = const [],
  });

  final int totalDebtMinutes;
  final List<SleepDebtDay> nights;

  @override
  Widget build(BuildContext context) {
    final measured = nights.where((n) => n.hasData).toList();
    final short = totalDebtMinutes > 0;
    return BrutalCard(
      color: AppColors.yellow,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const TileHeader(icon: Icons.bedtime_rounded, label: 'Giấc ngủ'),
          const SizedBox(height: AppSpacing.xs),
          if (measured.isEmpty) ...[
            Text('Chưa có dữ liệu ngủ', style: AppTypography.body),
            const IconLine(
              icon: Icons.edit_note_rounded,
              text: 'Ghi giấc ngủ ở tab Ngủ để thấy biểu đồ',
            ),
          ] else ...[
            TileValue(
              value: TodayFormat.duration(
                _mean(measured, (n) => n.sleptMinutes),
              ),
              status: short ? 'Thiếu ngủ' : 'Đủ giấc',
              statusColor: short ? AppColors.coral : AppColors.green,
            ),
            Text(
              'TB ${measured.length} đêm · cần '
              '${TodayFormat.duration(_mean(measured, (n) => n.needMinutes))}',
              style: tileCaption,
            ),
            const SizedBox(height: AppSpacing.sm),
            _NightBars(nights: nights),
            const SizedBox(height: AppSpacing.xs),
            IconLine(
              icon: Icons.nights_stay_outlined,
              text: _lastNight(nights),
            ),
            IconLine(
              icon: short
                  ? Icons.hourglass_bottom_rounded
                  : Icons.check_circle_outline_rounded,
              text: short
                  ? 'Nợ ${TodayFormat.duration(totalDebtMinutes)}'
                  : 'Không nợ ngủ',
            ),
          ],
        ],
      ),
    );
  }

  // Mean of [minutes] over nights with data
  static int _mean(
    List<SleepDebtDay> nights,
    int Function(SleepDebtDay) minutes,
  ) => nights.map(minutes).reduce((a, b) => a + b) ~/ nights.length;

  // The most recent night: "Đêm qua: 6h 30p" or "Đêm qua: chưa ghi"
  static String _lastNight(List<SleepDebtDay> nights) {
    final last = nights.reduce((a, b) => a.date.isAfter(b.date) ? a : b);
    return last.hasData
        ? 'Đêm qua: ${TodayFormat.duration(last.sleptMinutes)}'
        : 'Đêm qua: chưa ghi';
  }
}

class _NightBars extends StatelessWidget {
  const _NightBars({required this.nights});

  static const double _height = 44;

  final List<SleepDebtDay> nights;

  @override
  Widget build(BuildContext context) {
    // Read aloud instead of a table: one phrase per night
    final summary = [
      for (final n in nights)
        '${TodayFormat.weekdayLabel(n.date)}: '
            '${n.hasData ? TodayFormat.duration(n.sleptMinutes) : 'không có dữ liệu'}',
    ].join(', ');
    return Semantics(
      label: 'Giấc ngủ từng đêm, $summary',
      excludeSemantics: true,
      child: Column(
        children: [
          SizedBox(
            height: _height,
            width: double.infinity,
            child: CustomPaint(
              painter: _NightsPainter(
                nights: nights,
                below: AppColors.coral,
                enough: AppColors.green,
                ink: DefaultTextStyle.of(context).style.color ?? AppColors.ink,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Row(
            children: [
              for (final night in nights)
                Expanded(
                  child: Text(
                    TodayFormat.weekdayLabel(night.date),
                    textAlign: TextAlign.center,
                    style: AppTypography.label.copyWith(fontSize: 10),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// One bar per night, height = slept / need (capped at 125 %), rounded tops
/// on an ink baseline, a dashed target line at 100 %, and a dashed empty
/// outline for a night without data.
class _NightsPainter extends CustomPainter {
  _NightsPainter({
    required this.nights,
    required this.below,
    required this.enough,
    required this.ink,
  });

  static const double _cap = 1.25;

  final List<SleepDebtDay> nights;
  final Color below;
  final Color enough;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final slot = size.width / nights.length;
    final barWidth = (slot - 4).clamp(4.0, 14.0);
    final targetY = size.height - size.height / _cap;
    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = ink;
    for (var i = 0; i < nights.length; i++) {
      final night = nights[i];
      final left = slot * i + (slot - barWidth) / 2;
      if (!night.hasData) {
        // Faint, so a week with few logged nights does not look like a grid
        _dashedRect(
          canvas,
          Rect.fromLTRB(left, targetY, left + barWidth, size.height),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1
            ..color = ink.withValues(alpha: 0.35),
        );
        continue;
      }
      final ratio = night.needMinutes == 0
          ? _cap
          : (night.sleptMinutes / night.needMinutes).clamp(0.0, _cap);
      final top = size.height - size.height * ratio / _cap;
      final bar = RRect.fromRectAndCorners(
        Rect.fromLTRB(left, top, left + barWidth, size.height),
        topLeft: const Radius.circular(4),
        topRight: const Radius.circular(4),
      );
      canvas.drawRRect(
        bar,
        Paint()
          ..color = night.sleptMinutes < night.needMinutes ? below : enough,
      );
      canvas.drawRRect(bar, outline);
    }
    // Target = 100 % of the need
    _dashedLine(
      canvas,
      Offset(0, targetY),
      Offset(size.width, targetY),
      outline,
    );
    canvas.drawLine(
      Offset(0, size.height),
      Offset(size.width, size.height),
      outline..strokeWidth = 2,
    );
  }

  static void _dashedLine(Canvas canvas, Offset a, Offset b, Paint paint) {
    const dash = 4.0;
    final length = (b - a).distance;
    final step = (b - a) / length;
    for (var d = 0.0; d < length; d += dash * 2) {
      final end = d + dash > length ? length : d + dash;
      canvas.drawLine(a + step * d, a + step * end, paint);
    }
  }

  static void _dashedRect(Canvas canvas, Rect r, Paint paint) {
    _dashedLine(canvas, r.topLeft, r.topRight, paint);
    _dashedLine(canvas, r.topRight, r.bottomRight, paint);
    _dashedLine(canvas, r.bottomLeft, r.topLeft, paint);
  }

  @override
  bool shouldRepaint(_NightsPainter old) =>
      old.nights != nights || old.below != below || old.enough != enough;
}
