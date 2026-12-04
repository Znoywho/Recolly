import 'package:client/data/data.dart';

/// Estimate band of the alertness score (a UI heuristic, not a diagnosis).
enum AlertnessLevel {
  high('Đỉnh', 'hợp việc khó'),
  ok('Ổn', 'việc vừa sức'),
  low('Thấp', 'nghỉ / việc nhẹ');

  const AlertnessLevel(this.title, this.hint);
  final String title;
  final String hint;
}

/// Where alertness goes in the next hour.
enum AlertnessTrend {
  rising('đang lên'),
  steady('ổn định'),
  falling('đang giảm');

  const AlertnessTrend(this.label);
  final String label;
}

abstract final class TodayFormat {
  static String clock(DateTime time) =>
      '${_twoDigits(time.hour)}:${_twoDigits(time.minute)}';

  static String shortClock(DateTime time) =>
      '${time.hour}:${_twoDigits(time.minute)}';

  static String window(DateTime start, DateTime end) =>
      '${shortClock(start)}–${shortClock(end)}';

  static String sleepDebt(int minutes) {
    if (minutes <= 0) return 'Đủ giấc';
    final hours = minutes ~/ 60;
    final rest = minutes % 60;
    if (hours == 0) return '-${rest}p';
    if (rest == 0) return '-${hours}h';
    return '-${hours}h ${_twoDigits(rest)}p';
  }

  static String duration(int minutes) {
    final hours = minutes ~/ 60;
    final rest = minutes % 60;
    if (hours == 0) return '${rest}p';
    if (rest == 0) return '${hours}h';
    return '${hours}h ${_twoDigits(rest)}p';
  }

  static String weekdayLabel(DateTime date) =>
      date.weekday == DateTime.sunday ? 'CN' : 'T${date.weekday + 1}';

  static String greeting(DateTime now) => switch (now.hour) {
    < 11 => 'Chào buổi sáng',
    < 14 => 'Chào buổi trưa',
    < 18 => 'Chào buổi chiều',
    _ => 'Chào buổi tối',
  };

  /// Band of a 0–100 score: ≥ 70 high, 40–69 ok, < 40 low.
  static AlertnessLevel alertnessLevel(int score) => score >= 70
      ? AlertnessLevel.high
      : score >= 40
      ? AlertnessLevel.ok
      : AlertnessLevel.low;

  /// Trend = score(t + 60 min) − score(t) on the biorhythm curve, from the
  /// points nearest to those times: ≥ +5 rising, ≤ −5 falling, else steady.
  /// Null without awake points around [now].
  static AlertnessTrend? alertnessTrend(
    List<BiorhythmPoint> points,
    DateTime now,
  ) {
    final awake = points.where((p) => p.alertnessScore != null).toList();
    if (awake.isEmpty) return null;
    BiorhythmPoint nearest(DateTime t) => awake.reduce(
      (a, b) =>
          a.time.difference(t).abs() <= b.time.difference(t).abs() ? a : b,
    );
    final current = nearest(now);
    final later = nearest(now.add(const Duration(hours: 1)));
    // Both ends must be close to the asked times, or the curve does not cover them
    const slack = Duration(minutes: 30);
    if (current.time.difference(now).abs() > slack ||
        later.time.difference(now.add(const Duration(hours: 1))).abs() >
            slack) {
      return null;
    }
    final delta = later.alertnessScore! - current.alertnessScore!;
    if (delta >= 5) return AlertnessTrend.rising;
    if (delta <= -5) return AlertnessTrend.falling;
    return AlertnessTrend.steady;
  }

  /// When the next golden window is, said the way a person would:
  /// "Đang giờ vàng · còn 40p", "Giờ vàng 14:00 · còn 2h",
  /// "Giờ vàng 7:00 sáng mai", else with the weekday.
  static String goldenHint(BiorhythmWindow window, DateTime now) {
    final start = window.start.toLocal();
    final end = window.end.toLocal();
    if (!now.isBefore(start) && now.isBefore(end)) {
      return 'Đang giờ vàng · còn ${duration(end.difference(now).inMinutes)}';
    }
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(start.year, start.month, start.day);
    final days = day.difference(today).inDays;
    if (days == 0) {
      return 'Giờ vàng ${shortClock(start)} · còn '
          '${duration(start.difference(now).inMinutes)}';
    }
    if (days == 1) {
      return 'Giờ vàng ${shortClock(start)} ${_partOfDay(start)} mai';
    }
    return 'Giờ vàng ${shortClock(start)} ${weekdayLabel(start)}';
  }

  /// One line that ties the daily quote to how the person is right now,
  /// first match wins: late night or asleep → short on sleep (> 2 h debt)
  /// → low → peak → steady.
  static String motivationNudge({
    required AlertnessLevel? level,
    required bool asleep,
    required int debtMinutes,
    required DateTime now,
  }) {
    if (asleep || now.hour >= 22 || now.hour < 5) {
      return 'Khuya rồi, ngủ sớm để mai tỉnh táo hơn nha.';
    }
    if (debtMinutes > 120) {
      return 'Bạn đang nợ ngủ ${duration(debtMinutes)}: tối nay ngủ sớm hơn '
          'một chút là gỡ lại được.';
    }
    return switch (level) {
      AlertnessLevel.low =>
        'Năng lượng đang thấp: nghỉ 15 phút rồi quay lại, bạn sẽ làm tốt hơn.',
      AlertnessLevel.high =>
        'Đang là lúc đầu óc minh mẫn nhất: làm ngay việc khó nhất đi!',
      _ => 'Cứ đều đặn từng chút một, bạn đang đi đúng hướng.',
    };
  }

  static String _partOfDay(DateTime time) => switch (time.hour) {
    < 11 => 'sáng',
    < 14 => 'trưa',
    < 18 => 'chiều',
    _ => 'tối',
  };

  static String _twoDigits(int value) => value.toString().padLeft(2, '0');
}
