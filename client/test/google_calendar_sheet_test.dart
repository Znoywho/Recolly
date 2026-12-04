import 'package:client/core/di/repository_scope.dart';
import 'package:client/core/theme/app_theme.dart';
import 'package:client/data/data.dart';
import 'package:client/features/sync/calendar_push_page.dart';
import 'package:client/features/sync/google_calendar_sheet.dart';
import 'package:client/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('one-way is the default and the user picks the sync mode', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(393, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repos = AppRepositories.mock();

    await tester.pumpWidget(
      RepositoryScope(
        repositories: repos,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(body: GoogleCalendarSheet()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Two-way sync was removed: only one-way and paused are offered.
    expect((await repos.calendarSync.getStatus()).syncMode, SyncMode.push);
    expect(find.text('Một chiều: app → Google'), findsOneWidget);
    expect(find.text('Hai chiều'), findsNothing);

    await tester.tap(find.text('Tạm dừng'));
    await tester.pumpAndSettle();
    expect((await repos.calendarSync.getStatus()).syncMode, SyncMode.off);
    expect(find.text('Đang tạm dừng'), findsOneWidget);
    final syncNow = tester.widget<BrutalButton>(
      find.widgetWithText(BrutalButton, 'Đồng bộ ngay'),
    );
    expect(syncNow.onPressed, isNull); // nothing to sync while paused
    await tester.tap(find.text('3 sự kiện chờ'));
    await tester.pumpAndSettle();
    expect(find.byType(CalendarPushPage), findsNothing);
  });

  testWidgets('a Google clash is left out until the user says to add it', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(393, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      RepositoryScope(
        repositories: AppRepositories.mock(),
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const CalendarPushPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Mock G9: one study block already moved, one club meeting clashing
    expect(find.textContaining('Đã tự dời 1 khối ôn'), findsOneWidget);
    expect(find.textContaining('Trùng "Đi làm thêm"'), findsOneWidget);
    expect(find.text('Đẩy 1 mục lên Google'), findsOneWidget);

    await tester.tap(find.text('Vẫn thêm'));
    await tester.pumpAndSettle();
    expect(find.text('Đẩy 2 mục lên Google'), findsOneWidget);
    expect(find.text('Bỏ qua'), findsOneWidget);
  });
}
