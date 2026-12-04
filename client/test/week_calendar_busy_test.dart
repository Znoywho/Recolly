import 'dart:io';

import 'package:client/core/di/repository_scope.dart';
import 'package:client/core/theme/app_theme.dart';
import 'package:client/data/data.dart';
import 'package:client/features/calendar/week_calendar_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

// Loads the app font, so the golden image shows real text instead of boxes.
Future<void> loadAppFont() async {
  final loader = FontLoader('Be Vietnam Pro');
  for (final weight in ['Regular', 'SemiBold', 'ExtraBold']) {
    final bytes = File('assets/fonts/BeVietnamPro-$weight.ttf')
        .readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

void main() {
  testWidgets('a crowded day stays readable', (tester) async {
    await loadAppFont();
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final repos = AppRepositories.mock();
    // Next week's Monday: never today, so the picture has no "now" line,
    // a fixed scroll position and the same mock data every run
    final today = DateTime.now();
    final day = DateTime(
      today.year,
      today.month,
      today.day,
    ).add(Duration(days: 8 - today.weekday));
    DateTime at(int hour, [int minute = 0]) =>
        DateTime(day.year, day.month, day.day, hour, minute);
    // 4 classes at once, a 15-minute event, a long block, a late evening
    for (final (title, start, end, kind) in [
      ('Giải tích', at(7), at(9), EventKind.classSession),
      ('Vật lý', at(7, 30), at(9, 30), EventKind.classSession),
      ('Tiếng Anh', at(8), at(9), EventKind.classSession),
      ('Triết học', at(8, 15), at(10), EventKind.classSession),
      ('Gọi mentor', at(11), at(11, 15), EventKind.other),
      ('Ôn Cấu trúc dữ liệu', at(13), at(16), EventKind.study),
      ('Nghỉ', at(16), at(16, 30), EventKind.rest),
      ('Họp nhóm đồ án', at(19), at(20, 30), EventKind.other),
    ]) {
      await repos.events.createEvent(
        EventCreate(title: title, startAt: start, endAt: end, kind: kind),
      );
    }

    await tester.pumpWidget(
      RepositoryScope(
        repositories: repos,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const WeekCalendarPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pumpAndSettle();
    await tester.tap(find.text('T2'));
    await tester.pumpAndSettle();

    // Only the day's timeline: the header shows today's date, which changes
    final timeline = find.ancestor(
      of: find.textContaining('Giải tích'),
      matching: find.byType(ListView),
    );
    expect(tester.takeException(), isNull); // no overflow
    expect(find.text('Gọi mentor · 11:00'), findsOneWidget); // one-line block
    await expectLater(
      timeline,
      matchesGoldenFile('goldens/week_calendar_busy_morning.png'),
    );

    // The evening: a long study block, a break and a late meeting
    await tester.ensureVisible(find.text('Họp nhóm đồ án'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await expectLater(
      timeline,
      matchesGoldenFile('goldens/week_calendar_busy.png'),
    );

    // Dispose the page so its "now" timer is cancelled
    await tester.pumpWidget(const SizedBox());
  });
}
