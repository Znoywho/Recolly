import 'package:client/core/di/repository_scope.dart';
import 'package:client/core/theme/app_theme.dart';
import 'package:client/data/data.dart';
import 'package:client/features/today/today_page.dart';
import 'package:client/features/today/widgets/today_skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// Pumps Home with mock data that takes 300 ms per call, like the real network.
Future<void> pumpToday(WidgetTester tester, {required int reloadSignal}) =>
    tester.pumpWidget(
      RepositoryScope(
        repositories: _repos,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(body: TodayPage(reloadSignal: reloadSignal)),
        ),
      ),
    );

final _repos = AppRepositories.mock(latency: const Duration(milliseconds: 300));

void main() {
  testWidgets('coming back to Home reloads it without blanking the page', (
    tester,
  ) async {
    await pumpToday(tester, reloadSignal: 0);
    expect(find.byType(TodaySkeleton), findsOneWidget); // first load
    await tester.pump(const Duration(seconds: 1)); // mock calls finish
    await tester.pumpAndSettle();
    expect(find.byType(TodaySkeleton), findsNothing);

    await pumpToday(tester, reloadSignal: 1); // the user returned to the tab
    await tester.pump(const Duration(milliseconds: 100)); // reload in flight
    expect(find.byType(TodaySkeleton), findsNothing); // old content stays
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.byType(TodaySkeleton), findsNothing);
  });
}
