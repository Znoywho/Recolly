import 'package:client/core/di/repository_scope.dart';
import 'package:client/core/theme/app_theme.dart';
import 'package:client/data/data.dart';
import 'package:client/features/calendar/event_edit_sheet.dart';
import 'package:client/features/timetable/edit_subject_sheet.dart';
import 'package:client/features/timetable/scan_result_page.dart';
import 'package:client/features/todo/todo_form_page.dart';
import 'package:client/widgets/edit_fields.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<AppRepositories> pump(WidgetTester tester, Widget home) async {
  tester.view.physicalSize = const Size(393, 852);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final repositories = AppRepositories.mock();
  await tester.pumpWidget(
    RepositoryScope(
      repositories: repositories,
      child: MaterialApp(theme: AppTheme.light(), home: home),
    ),
  );
  return repositories;
}

void main() {
  test('voice draft edit clears deadline and retains a free estimate', () {
    final draft = TodoDraft(
      title: 'Nộp báo cáo',
      category: TodoCategory.assignment,
      priority: Priority.high,
      deadlineAt: DateTime(2026, 12, 10, 23, 59),
      estimatedMinutes: 30,
      difficulty: 4,
    );

    final edited = draft.copyWith(clearDeadline: true, estimatedMinutes: 45);
    expect(edited.deadlineAt, isNull);
    expect(edited.estimatedMinutes, 45);
    expect(edited.difficulty, 4);
  });

  testWidgets('shared date and minutes fields clear and accept a free value', (
    tester,
  ) async {
    DateTime? date = DateTime(2026, 12, 5, 10);
    int? minutes;
    await pump(
      tester,
      StatefulBuilder(
        builder: (context, setState) => Scaffold(
          body: Column(
            children: [
              DateTimeField(
                label: 'Hạn',
                value: date,
                clearLabel: 'Bỏ hạn',
                onChanged: (value) => setState(() => date = value),
              ),
              MinutesField(
                value: minutes,
                onChanged: (value) => setState(() => minutes = value),
              ),
            ],
          ),
        ),
      ),
    );

    await tester.tap(find.text('Bỏ hạn'));
    await tester.pump();
    expect(date, isNull);

    await tester.enterText(find.byType(TextField), '45');
    await tester.pump();
    expect(minutes, 45);
  });

  testWidgets('event editor saves title, location and note through the repo', (
    tester,
  ) async {
    final repos = AppRepositories.mock();
    final now = DateTime.now();
    final event = (await repos.events.listEvents(
      from: now.subtract(const Duration(days: 8)),
      to: now.add(const Duration(days: 8)),
    )).firstWhere((e) => e.title == 'Họp CLB Tin học');

    await tester.pumpWidget(
      RepositoryScope(
        repositories: repos,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => EventEditSheet.show(
                  context,
                  event: event,
                  repo: repos.events,
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'Họp nhóm');
    await tester.enterText(fields.at(1), 'Phòng 204');
    await tester.enterText(fields.at(2), 'Chuẩn bị nội dung');
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();

    final saved = await repos.events.getEvent(event.id);
    expect(saved.title, 'Họp nhóm');
    expect(saved.location, 'Phòng 204');
    expect(saved.description, 'Chuẩn bị nội dung');
  });

  testWidgets('todo form keeps difficulty and saves a custom duration', (
    tester,
  ) async {
    final repos = AppRepositories.mock();
    final todo = await repos.todos.createTodo(
      const TodoCreate(
        title: 'Ôn chương 2',
        difficulty: 3,
        estimatedMinutes: 30,
      ),
    );
    await tester.pumpWidget(
      RepositoryScope(
        repositories: repos,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: TodoFormPage(todo: todo),
        ),
      ),
    );

    await tester.drag(find.byType(ListView), const Offset(0, -500));
    await tester.pumpAndSettle();
    await tester.tap(find.text('5'));
    await tester.enterText(find.byType(TextField).last, '45');
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();

    final saved = await repos.todos.getTodo(todo.id);
    expect(saved.difficulty, 5);
    expect(saved.estimatedMinutes, 45);
  });

  testWidgets('subject edit can return multiple weekdays', (tester) async {
    final now = DateUtils.dateOnly(DateTime.now());
    final subject = SubjectDraft(
      name: 'Cơ sở dữ liệu',
      dayOfWeek: 1,
      startTime: const ClockTime(8, 0),
      endTime: const ClockTime(10, 0),
      startDate: now,
      endDate: now.add(const Duration(days: 100)),
    );
    Object? result;
    await pump(
      tester,
      Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async {
              result = await showEditSubjectSheet(
                context,
                subject,
                multiDay: true,
              );
            },
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('T3'));
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect(result, isA<List<SubjectDraft>>());
    expect((result! as List<SubjectDraft>).map((s) => s.dayOfWeek), [1, 2]);
  });

  testWidgets('renaming a scanned session keeps it in its original card', (
    tester,
  ) async {
    final now = DateUtils.dateOnly(DateTime.now());
    SubjectDraft session(int day) => SubjectDraft(
      name: 'Lập trình',
      code: 'CS1',
      dayOfWeek: day,
      startTime: const ClockTime(8, 0),
      endTime: const ClockTime(10, 0),
      startDate: now,
      endDate: now.add(const Duration(days: 100)),
    );
    await pump(tester, ScanResultPage(subjects: [session(1), session(3)]));
    await tester.tap(find.text('T2 08:00–10:00'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Lập trình nâng cao');
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect(find.byType(Checkbox), findsOneWidget);
    expect(find.text('Lập trình nâng cao'), findsOneWidget);
  });
}
