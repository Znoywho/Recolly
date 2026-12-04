import 'package:client/core/di/repository_scope.dart';
import 'package:client/core/theme/app_theme.dart';
import 'package:client/data/data.dart';
import 'package:client/features/calendar/week_calendar_page.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'week_calendar_busy_test.dart' show loadAppFont;

void main() {
  test('drag distance snaps to 15 minutes', () {
    expect(dragSnapMinutes(hourHeight), 60);
    expect(dragSnapMinutes(hourHeight / 4 + 3), 15);
    expect(dragSnapMinutes(-hourHeight / 2), -30);
    expect(dragSnapMinutes(5), 0);
  });

  testWidgets('hold and drag an event down one hour moves it', (tester) async {
    await loadAppFont();
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final repos = AppRepositories.mock();
    // Next week's Monday, so the day has no other mock events
    final today = DateTime.now();
    final monday = DateTime(
      today.year,
      today.month,
      today.day,
    ).add(Duration(days: 8 - today.weekday));
    final created = await repos.events.createEvent(
      EventCreate(
        title: 'Kéo thử',
        startAt: monday.add(const Duration(hours: 10)),
        endAt: monday.add(const Duration(hours: 11)),
      ),
    );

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

    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Kéo thử')),
    );
    await tester.pump(kLongPressTimeout + const Duration(milliseconds: 100));
    await gesture.moveBy(const Offset(0, hourHeight));
    await tester.pump();
    expect(
      find.text('11:00'),
      findsOneWidget,
    ); // new start shown while dragging
    await gesture.up();
    await tester.pumpAndSettle();

    final moved = await repos.events.getEvent(created.id);
    expect(moved.startAt, monday.add(const Duration(hours: 11)));
    expect(moved.endAt, monday.add(const Duration(hours: 12)));

    await tester.pumpWidget(const SizedBox()); // stop the "now" timer
  });
}
