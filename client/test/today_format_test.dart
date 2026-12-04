import 'package:client/data/data.dart';
import 'package:client/features/today/today_format.dart';
import 'package:flutter_test/flutter_test.dart';

// One awake sample of the biorhythm curve with the given score.
BiorhythmPoint point(DateTime time, int? score) => BiorhythmPoint(
  time: time,
  asleep: score == null,
  sleepState: SleepState.typical,
  processS: 0.5,
  processC: 0,
  upperThreshold: 0.8,
  lowerThreshold: 0.2,
  alertness: 0,
  alertnessScore: score,
);

void main() {
  final now = DateTime(2026, 12, 4, 19, 50);

  test('alertness bands', () {
    expect(TodayFormat.alertnessLevel(70), AlertnessLevel.high);
    expect(TodayFormat.alertnessLevel(69), AlertnessLevel.ok);
    expect(TodayFormat.alertnessLevel(40), AlertnessLevel.ok);
    expect(TodayFormat.alertnessLevel(39), AlertnessLevel.low);
  });

  test('trend compares now with one hour later', () {
    List<BiorhythmPoint> curve(int a, int b) => [
      point(now.subtract(const Duration(minutes: 5)), a),
      point(now.add(const Duration(minutes: 55)), b),
    ];
    expect(
      TodayFormat.alertnessTrend(curve(40, 46), now),
      AlertnessTrend.rising,
    );
    expect(
      TodayFormat.alertnessTrend(curve(40, 36), now),
      AlertnessTrend.steady,
    );
    expect(
      TodayFormat.alertnessTrend(curve(40, 35), now),
      AlertnessTrend.falling,
    );
    expect(TodayFormat.alertnessTrend(const [], now), isNull);
    // The curve ends before the next hour: no trend rather than a wrong one
    expect(TodayFormat.alertnessTrend([point(now, 40)], now), isNull);
    // Asleep samples carry no score and are skipped
    expect(TodayFormat.alertnessTrend([point(now, null)], now), isNull);
  });

  test('the nudge follows the state, night first', () {
    String nudge({
      AlertnessLevel? level = AlertnessLevel.ok,
      bool asleep = false,
      int debt = 0,
      int hour = 15,
    }) => TodayFormat.motivationNudge(
      level: level,
      asleep: asleep,
      debtMinutes: debt,
      now: DateTime(2026, 12, 4, hour),
    );
    expect(nudge(hour: 23), startsWith('Khuya rồi'));
    expect(nudge(asleep: true), startsWith('Khuya rồi'));
    expect(nudge(debt: 180, level: AlertnessLevel.low), contains('nợ ngủ 3h'));
    expect(
      nudge(level: AlertnessLevel.low),
      startsWith('Năng lượng đang thấp'),
    );
    expect(nudge(level: AlertnessLevel.high), contains('việc khó nhất'));
    expect(nudge(level: null), startsWith('Cứ đều đặn'));
  });

  test('golden hint says when, in plain words', () {
    BiorhythmWindow window(DateTime start, int hours) => BiorhythmWindow(
      start: start,
      end: start.add(Duration(hours: hours)),
      meanKssPred: 3,
      alertnessScore: 80,
    );
    expect(
      TodayFormat.goldenHint(window(DateTime(2026, 12, 4, 19), 2), now),
      'Đang giờ vàng · còn 1h 10p',
    );
    expect(
      TodayFormat.goldenHint(window(DateTime(2026, 12, 4, 21), 1), now),
      'Giờ vàng 21:00 · còn 1h 10p',
    );
    expect(
      TodayFormat.goldenHint(window(DateTime(2026, 12, 5, 7), 3), now),
      'Giờ vàng 7:00 sáng mai',
    );
    expect(
      TodayFormat.goldenHint(window(DateTime(2026, 12, 7, 9), 2), now),
      'Giờ vàng 9:00 T2',
    );
  });
}
