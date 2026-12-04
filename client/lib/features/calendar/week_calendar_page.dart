import 'dart:async';

import 'package:client/core/di/repository_scope.dart';
import 'package:client/data/data.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';
import '../../widgets/widgets.dart';
import '../todo/todo_list_page.dart';
import 'event_detail_page.dart';

// R28: week calendar (Figma "Lịch tuần" 12:1925).
// Week strip on top, timeline 0h–23h (whole day) of the selected day below.
// R29: "Xếp lịch ôn" asks CP-SAT for study blocks, user picks some, then saves.
// R58: tapping a saved event opens EventDetailSheet.

const int firstHour = 0;
const int lastHour = 24;
// Android Calendar's default day view uses 64 dp per hour and a 24 px minimum event
const double hourHeight = 64;
const double hourLabelWidth = 40;
// Accent fills (yellow, coral) are the same in light and dark mode, so dark
// text always reads on them, while AppColors.ink turns light in dark mode
const Color onAccent = Color(0xFF111111);
const double minBlockHeight = 28;
// Below this a block shows one line: "Title · 07:30"
const double compactBlockHeight = 44;
const Color skeletonColor = Color(0xFFE4DFD2);

// Placeholder blocks while loading (start hour, end hour, full width)
const skeletonSlots = [
  (7.0, 9.0, false),
  (9.5, 11.0, false),
  (12.0, 14.0, false),
  (15.0, 17.0, false),
  (18.0, 20.0, false),
  (20.0, 22.0, false),
  (22.0, 24.0, true),
];

const weekdayNames = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
// Why a todo could not be scheduled (UnscheduledTodo.reason)
const unscheduledReasons = {
  'NOT_ENOUGH_TIME_BEFORE_DEADLINE': 'Không đủ thời gian trước deadline',
  'MISSING_DEADLINE': 'Chưa có deadline',
  'MISSING_ESTIMATE': 'Chưa có thời lượng ước tính',
  'DEADLINE_PASSED': 'Đã quá deadline',
  'DAILY_LIMIT_REACHED': 'Đã đủ giờ học mỗi ngày',
  'ALREADY_SCHEDULED': 'Đã có lịch ôn',
};

const weekdayLongNames = [
  'Thứ Hai',
  'Thứ Ba',
  'Thứ Tư',
  'Thứ Năm',
  'Thứ Sáu',
  'Thứ Bảy',
  'Chủ Nhật',
];

/// Drag distance in minutes, snapped to 15: Δ = round(dy / hourHeight · 60 / 15) · 15
int dragSnapMinutes(double dy) => (dy / hourHeight * 60 / 15).round() * 15;

// One block on the timeline: an event, a suggested block, or a todo deadline
// (a point in time, drawn as a marker line instead of a block).
class CalendarBlock {
  CalendarBlock({
    required this.title,
    required this.start,
    required this.end,
    required this.color,
    this.textColor = AppColors.ink,
    this.icon,
    this.fullWidth = false,
    this.event,
    this.todo,
    this.suggested,
  });

  final String title;
  final DateTime start;
  final DateTime end;
  final Color color;
  final Color textColor;
  final IconData? icon;
  final bool fullWidth;
  final CalendarEvent? event;
  final Todo? todo;

  // Not saved yet, comes from /schedule/generate (R29)
  final ScheduleBlock? suggested;

  // Column inside the lane when blocks overlap (set by layoutColumns)
  int col = 0;
  int cols = 1;
}

class WeekCalendarPage extends StatefulWidget {
  const WeekCalendarPage({super.key, this.onImportTimetable});

  // Empty state button, goes to "Nhập thời khóa biểu" (R13)
  final VoidCallback? onImportTimetable;

  @override
  State<WeekCalendarPage> createState() => _WeekCalendarPageState();
}

class _WeekCalendarPageState extends State<WeekCalendarPage> {
  late DateTime selectedDay = dateOnly(DateTime.now());
  List<CalendarEvent> events = [];
  List<Todo> deadlines = [];
  List<BiorhythmWindow> goldenHours = [];
  // Afternoon dip and other low-alertness windows (biorhythm lowWindows)
  List<BiorhythmWindow> lowHours = [];
  bool loading = true;
  bool started = false;
  String? error;
  int loadId = 0;

  // R29 suggestion state
  ScheduleSuggestion? suggestion;
  Set<int> picked = {};
  Map<String, String> todoTitles = {};
  bool generating = false;
  bool applying = false;

  // Drag to move: the block held down and how far it has been dragged
  CalendarBlock? dragging;
  // Finger offset while dragging; only the dragged block listens, so the rest
  // of the timeline is not rebuilt on every move
  final dragDy = ValueNotifier<double>(0);
  bool dropping = false;

  // Moves the "now" line every minute
  late final Timer nowTimer;

  // Placed at the hour to show first; scrolled to after a day loads
  final scrollAnchor = GlobalKey();
  bool pendingScroll = true;

  DateTime get weekStart =>
      selectedDay.subtract(Duration(days: selectedDay.weekday - 1));

  @override
  void initState() {
    super.initState();
    nowTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted && sameDay(selectedDay, DateTime.now())) setState(() {});
    });
  }

  @override
  void dispose() {
    dragDy.dispose();
    nowTimer.cancel();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!started) {
      started = true;
      loadWeek();
    }
  }

  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static bool sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  // [quiet]: refresh in place after a drag, without the loading skeleton
  Future<void> loadWeek({bool quiet = false}) async {
    final repos = RepositoryScope.of(context);
    // Only the newest load may update the screen (fast week switching)
    final id = ++loadId;
    final from = weekStart;
    final to = from.add(const Duration(days: 7));
    if (!quiet) {
      setState(() {
        loading = true;
        error = null;
      });
    }
    try {
      final eventList = await repos.events.listEvents(from: from, to: to);
      final todoPage = await repos.todos.listTodos(
        query: TodoQuery(dueAfter: from, dueBefore: to),
        limit: 100,
      );
      if (!mounted || id != loadId) return;
      setState(() {
        events = eventList;
        deadlines = todoPage.items
            .where((t) => t.deadlineAt != null && t.status != TodoStatus.done)
            .toList();
        loading = false;
      });
    } catch (e) {
      if (!mounted || id != loadId) return;
      setState(() {
        loading = false;
        error =
            'Không tải được dữ liệu. Kiểm tra Wi-Fi hoặc 4G rồi thử lại nhé.';
      });
    }
    loadGoldenHours();
  }

  // Golden hours come from Process S/C (biorhythm API).
  Future<void> loadGoldenHours() async {
    final day = selectedDay;
    try {
      final bio = await RepositoryScope.of(context).sleep
          .getBiorhythm(date: day, days: 1);
      if (!mounted || day != selectedDay) return;
      setState(() {
        goldenHours = bio.peakWindows;
        lowHours = bio.lowWindows;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        goldenHours = [];
        lowHours = [];
      });
    }
  }

  void changeWeek(int step) {
    selectedDay = selectedDay.add(Duration(days: 7 * step));
    // Scroll on a new day or week only: a reload after an edit keeps the place
    pendingScroll = true;
    loadWeek();
  }

  void selectDay(DateTime day) {
    setState(() {
      selectedDay = day;
      goldenHours = [];
      lowHours = [];
      pendingScroll = true;
    });
    loadGoldenHours();
  }

  // True when [start, end) shows on the selected day's 0h–24h timeline.
  // Events crossing midnight (e.g. bedtime 23:00–07:00) show on both days.
  bool onSelectedDay(DateTime start, DateTime end) {
    final from = DateTime(
      selectedDay.year,
      selectedDay.month,
      selectedDay.day,
      firstHour,
    );
    final to = selectedDay.add(const Duration(days: 1));
    return start.isBefore(to) && end.isAfter(from);
  }

  List<CalendarBlock> blocksOfDay() {
    final blocks = <CalendarBlock>[];
    for (final e in events) {
      if (e.allDay || !onSelectedDay(e.startAt.toLocal(), e.endAt.toLocal())) {
        continue;
      }
      blocks.add(
        CalendarBlock(
          title: e.title,
          start: e.startAt.toLocal(),
          end: e.endAt.toLocal(),
          color: colorOf(e.kind),
          textColor: e.kind == EventKind.bedtime
              ? AppColors.white
              : AppColors.ink,
          icon: e.kind == EventKind.bedtime ? Icons.nightlight_round : null,
          fullWidth: e.kind == EventKind.bedtime,
          event: e,
        ),
      );
    }
    for (final t in deadlines) {
      final due = t.deadlineAt!.toLocal();
      if (!sameDay(due, selectedDay)) continue;
      blocks.add(
        CalendarBlock(
          title: 'Hạn: ${t.title}',
          start: due,
          end: due,
          color: AppColors.coral,
          todo: t,
        ),
      );
    }
    for (final b in suggestion?.blocks ?? <ScheduleBlock>[]) {
      final start = b.startAt.toLocal();
      final end = b.endAt.toLocal();
      if (!onSelectedDay(start, end)) continue;
      final on = picked.contains(b.index);
      blocks.add(
        CalendarBlock(
          title: b.title,
          start: start,
          end: end,
          color: on ? colorOf(b.kind) : AppColors.disabled,
          textColor: on && b.kind == EventKind.bedtime
              ? AppColors.white
              : AppColors.ink,
          icon: on ? Icons.check_box : Icons.check_box_outline_blank,
          fullWidth: b.kind == EventKind.bedtime,
          suggested: b,
        ),
      );
    }
    blocks.sort((a, b) => a.start.compareTo(b.start));
    layoutColumns(blocks);
    return blocks;
  }

  // Blocks that overlap in time share the lane side by side.
  // Bedtime (full width) blocks are left out.
  void layoutColumns(List<CalendarBlock> blocks) {
    // A block is drawn at least minBlockHeight tall, so count that as its end
    final minMinutes = (minBlockHeight / hourHeight * 60).round();
    DateTime shownEnd(CalendarBlock b) {
      final minEnd = b.start.add(Duration(minutes: minMinutes));
      return b.end.isAfter(minEnd) ? b.end : minEnd;
    }

    var group = <CalendarBlock>[];
    var colEnds = <DateTime>[];
    DateTime? groupEnd;

    void closeGroup() {
      for (final b in group) {
        b.cols = colEnds.length;
      }
      group = [];
      colEnds = [];
      groupEnd = null;
    }

    // Deadlines are marker lines, so they never take a column from an event
    for (final b in blocks.where((b) => !b.fullWidth && b.todo == null)) {
      if (groupEnd != null && !b.start.isBefore(groupEnd!)) closeGroup();
      var col = colEnds.indexWhere((end) => !b.start.isBefore(end));
      if (col == -1) {
        col = colEnds.length;
        colEnds.add(shownEnd(b));
      } else {
        colEnds[col] = shownEnd(b);
      }
      b.col = col;
      group.add(b);
      final end = shownEnd(b);
      if (groupEnd == null || end.isAfter(groupEnd!)) groupEnd = end;
    }
    closeGroup();
  }

  static Color colorOf(EventKind kind) => switch (kind) {
    EventKind.classSession => AppColors.white,
    EventKind.study => AppColors.green,
    EventKind.rest => AppColors.teal,
    EventKind.bedtime => AppColors.slate,
    EventKind.other => AppColors.yellow,
  };

  static String two(int n) => n.toString().padLeft(2, '0');

  static String hhmm(DateTime d) => '${two(d.hour)}:${two(d.minute)}';

  static String shortHour(DateTime d) =>
      d.minute == 0 ? '${d.hour}h' : '${d.hour}h${two(d.minute)}';

  String weekLabel() {
    final end = weekStart.add(const Duration(days: 6));
    if (weekStart.month == end.month) {
      return 'Tuần ${weekStart.day} – ${end.day} tháng ${end.month}, ${end.year}';
    }
    return 'Tuần ${weekStart.day}/${weekStart.month} – ${end.day}/${end.month}, ${end.year}';
  }

  void showSnack(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  String errorText(Object e) {
    if (e is ApiException) {
      if (e.isNetworkError) return 'Không có mạng, thử lại sau nhé.';
      if (e.code == 'HEALTH_PROFILE_NOT_FOUND') {
        return 'Bạn cần nhập hồ sơ giấc ngủ trước khi xếp lịch.';
      }
      if (e.code == 'SUGGESTION_EXPIRED') {
        return 'Lịch đề xuất đã hết hạn, bấm nút xếp lịch lại nhé.';
      }
    }
    return 'Có lỗi xảy ra, thử lại sau nhé.';
  }

  // S1: ask the server for study blocks of the week being viewed.
  Future<void> generateSchedule() async {
    final today = dateOnly(DateTime.now());
    final weekEnd = weekStart.add(const Duration(days: 6));
    if (weekEnd.isBefore(today)) {
      showSnack('Tuần này đã qua, chọn tuần khác nhé.');
      return;
    }
    final from = weekStart.isBefore(today) ? today : weekStart;
    final repos = RepositoryScope.of(context);
    setState(() => generating = true);
    showSnack('Đang xếp lịch ôn...');
    try {
      final result = await repos.schedule.generate(
        ScheduleRequest(from: from, to: weekEnd),
      );
      // Titles for the "could not schedule" card
      final todoPage = await repos.todos.listTodos(limit: 100);
      if (!mounted) return;
      setState(() {
        suggestion = result;
        picked = {for (final b in result.blocks) b.index};
        todoTitles = {for (final t in todoPage.items) t.id: t.title};
        generating = false;
      });
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      if (result.blocks.isEmpty && result.unscheduled.isEmpty) {
        showSnack('Không có việc nào cần xếp lịch.');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => generating = false);
      showSnack(errorText(e));
    }
  }

  // S2: save the picked blocks as events, then reload the week.
  Future<void> applySchedule() async {
    final s = suggestion;
    if (s == null || picked.isEmpty) return;
    setState(() => applying = true);
    try {
      final result = await RepositoryScope.of(context).schedule
          .apply(s.suggestionId, blockIndexes: picked.toList()..sort());
      if (!mounted) return;
      setState(() {
        suggestion = null;
        applying = false;
      });
      showSnack('Đã lưu ${result.events.length} khối vào lịch.');
      loadWeek();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        applying = false;
        if (e is ApiException && e.code == 'SUGGESTION_EXPIRED') {
          suggestion = null;
        }
      });
      showSnack(errorText(e));
    }
  }

  void cancelSuggestion() => setState(() => suggestion = null);

  void togglePick(ScheduleBlock b) {
    setState(() {
      if (!picked.remove(b.index)) picked.add(b.index);
    });
  }

  // R58: open the event detail sheet, reload when it changed.
  // Blocks are rebuilt on every build, so the dragged one is found by event + start
  bool isDragged(CalendarBlock b) =>
      dragging != null &&
      b.event?.id == dragging!.event?.id &&
      b.start == dragging!.start;

  // Saved events can be dragged; bedtime and suggested blocks cannot
  static bool canDrag(CalendarBlock b) =>
      b.event != null &&
      b.suggested == null &&
      b.event!.kind != EventKind.bedtime;

  // Drop a dragged block: save the new start (same length). A recurring
  // instance moves alone, like "Chỉ buổi này".
  Future<void> dropBlock() async {
    final b = dragging;
    final delta = Duration(minutes: dragSnapMinutes(dragDy.value));
    if (b == null || delta == Duration.zero) {
      setState(() => dragging = null);
      dragDy.value = 0;
      return;
    }
    final e = b.event!;
    // Show it at the new time right away; the server answer only confirms
    final moved = CalendarEvent.fromJson({
      ...e.toJson(),
      'start_at': formatDateTime(e.startAt.add(delta)),
      'end_at': formatDateTime(e.endAt.add(delta)),
    });
    setState(() {
      events = [for (final x in events) identical(x, e) ? moved : x];
      dragging = null;
      dropping = true;
    });
    dragDy.value = 0;
    try {
      final saved = await RepositoryScope.of(context).events.updateEvent(
        e.id,
        EventUpdate(
          startAt: moved.startAt,
          endAt: moved.endAt,
          occurrenceStart: e.occurrenceStart,
        ),
      );
      if (!mounted) return;
      final clash = saved.googleClashes.firstOrNull;
      showSnack(
        clash == null
            ? 'Đã dời sang ${hhmm(saved.startAt.toLocal())}.'
            : 'Đã dời sang ${hhmm(saved.startAt.toLocal())}, trùng "${clash.title}" trên Google.',
      );
    } catch (_) {
      if (mounted) showSnack('Không dời được, thử lại nhé.');
    } finally {
      if (mounted) {
        setState(() => dropping = false);
        // Pick up what the server changed (moved study blocks, new ids)
        await loadWeek(quiet: true);
      }
    }
  }

  Future<void> openEvent(CalendarEvent e) async {
    final start = e.startAt.toLocal();
    final end = e.endAt.toLocal();
    final golden = goldenHours.any(
      (w) => w.start.toLocal().isBefore(end) && w.end.toLocal().isAfter(start),
    );
    final result = await EventDetailSheet.show(
      context,
      event: e,
      repo: RepositoryScope.of(context).events,
      golden: golden,
    );
    if (result == null || !mounted) return;
    loadWeek();
    if (result == 'deleted' && e.kind == EventKind.study) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: const Text('Đã xóa khối ôn.'),
            action: SnackBarAction(
              label: 'Xếp lại',
              onPressed: generateSchedule,
            ),
          ),
        );
    } else {
      showSnack(switch (result) {
        'deleted' => 'Đã xóa.',
        'edited' => 'Đã lưu thay đổi.',
        _ => 'Đã dời giờ.',
      });
    }
  }

  void showBlock(CalendarBlock block) {
    if (block.suggested != null) {
      togglePick(block.suggested!);
      return;
    }
    if (block.event != null) {
      openEvent(block.event!);
      return;
    }
    // Todo deadline: simple info sheet
    final e = block.event;
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.cream,
      builder: (context) => Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(block.title, style: AppTypography.subtitle),
            const SizedBox(height: AppSpacing.xs),
            if (block.todo == null)
              Text(
                '${hhmm(block.start)} - ${hhmm(block.end)}',
                style: AppTypography.label,
              ),
            if (e?.location != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text('Phòng: ${e!.location}', style: AppTypography.body),
            ],
            if (e?.description != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(e!.description!, style: AppTypography.body),
            ],
            if (block.todo != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Deadline lúc ${hhmm(block.end)}',
                style: AppTypography.body,
              ),
            ],
            const SizedBox(height: AppSpacing.md),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final blocks = blocksOfDay();
    if (pendingScroll && !loading) {
      pendingScroll = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final anchor = scrollAnchor.currentContext;
        if (anchor != null && anchor.mounted) {
          Scrollable.ensureVisible(
            anchor,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      });
    }
    // Header, week strip and day title stay put; only the day scrolls
    return Scaffold(
      backgroundColor: AppColors.cream,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.xs,
                AppSpacing.lg,
                AppSpacing.sm,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  header(),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(weekLabel(), style: AppTypography.label),
                  const SizedBox(height: AppSpacing.sm),
                  weekStrip(),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${weekdayLongNames[selectedDay.weekday - 1]}, '
                        '${selectedDay.day} tháng ${selectedDay.month}',
                        style: AppTypography.label,
                      ),
                      if (!loading && error == null)
                        Text(
                          '${blocks.length} sự kiện',
                          style: AppTypography.label.copyWith(
                            fontWeight: AppTypography.regular,
                          ),
                        ),
                    ],
                  ),
                  // Legend of the striped bands; up here it never covers an event
                  if (!loading && error == null) bandLegend(),
                ],
              ),
            ),
            Expanded(
              // Repaints of the scrolling day stay inside it
              child: RepaintBoundary(
                child: RefreshIndicator(
                  onRefresh: loadWeek,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.sm,
                      AppSpacing.lg,
                      AppSpacing.whitespace,
                    ),
                    children: [
                      // Only while a suggestion is shown, so the screen stays as Figma
                      if (error == null && suggestion != null) ...[
                        scheduleBar(suggestion!),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      if (error != null)
                        statusCard(
                          color: AppColors.coral,
                          icon: Icons.wifi_off_rounded,
                          title: 'Mất kết nối',
                          message: error!,
                          button: 'Thử lại',
                          onPressed: loadWeek,
                        )
                      else
                        timeline(loading ? [] : blocks),
                      if (suggestion != null &&
                          suggestion!.unscheduled.isNotEmpty)
                        unscheduledCard(suggestion!.unscheduled),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> openTodos() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const TodoListPage()),
    );
    // Deadlines may have changed
    if (mounted) loadWeek();
  }

  Widget header() {
    return SizedBox(
      height: 44,
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Tháng ${selectedDay.month}',
              style: AppTypography.title,
            ),
          ),
          // Figma 313:33: opens the todo list
          BrutalIconButton(
            icon: Icons.checklist,
            size: 36,
            iconSize: 18,
            color: AppColors.teal,
            onPressed: openTodos,
          ),
          const SizedBox(width: AppSpacing.xs),
          // R29: not in Figma, so a small button next to the week arrows
          Tooltip(
            message: 'Xếp lịch ôn',
            child: BrutalIconButton(
              icon: Icons.auto_awesome,
              size: 36,
              iconSize: 18,
              color: AppColors.yellow,
              onPressed: generating || loading || suggestion != null
                  ? null
                  : generateSchedule,
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          BrutalIconButton(
            icon: Icons.chevron_left,
            size: 36,
            iconSize: 18,
            onPressed: () => changeWeek(-1),
          ),
          const SizedBox(width: AppSpacing.xs),
          BrutalIconButton(
            icon: Icons.chevron_right,
            size: 36,
            iconSize: 18,
            onPressed: () => changeWeek(1),
          ),
        ],
      ),
    );
  }

  Widget weekStrip() {
    return Row(
      children: [
        for (var i = 0; i < 7; i++) ...[
          if (i > 0) const SizedBox(width: 7),
          Expanded(child: dayPill(weekStart.add(Duration(days: i)), i)),
        ],
      ],
    );
  }

  Widget dayPill(DateTime day, int index) {
    final selected = sameDay(day, selectedDay);
    return GestureDetector(
      onTap: () => selectDay(day),
      child: Container(
        height: 60,
        decoration: AppTheme.brutalBox(
          color: selected ? AppColors.green : AppColors.white,
          borderRadius: AppRadii.pillAll,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(weekdayNames[index], style: AppTypography.label),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              '${day.day}',
              style: AppTypography.body.copyWith(
                fontWeight: selected
                    ? AppTypography.extraBold
                    : AppTypography.regular,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Offset on the selected day's timeline; times on other days are clamped.
  double topOf(DateTime t) {
    final dayStart = DateTime(
      selectedDay.year,
      selectedDay.month,
      selectedDay.day,
      firstHour,
    );
    final hours = t.difference(dayStart).inMinutes / 60;
    return hours.clamp(0, (lastHour - firstHour).toDouble()) * hourHeight;
  }

  Widget timeline(List<CalendarBlock> blocks) {
    const height = (lastHour - firstHour) * hourHeight;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final laneWidth = width - hourLabelWidth - 14;
        final items = blocks.where((b) => b.todo == null).toList();
        final deadlines = blocks.where((b) => b.todo != null).toList();
        // Golden and low windows of this day, hidden when the day is empty
        List<BiorhythmWindow> ofDay(List<BiorhythmWindow> windows) =>
            blocks.isEmpty
            ? const []
            : windows
                  .where((w) => sameDay(w.start.toLocal(), selectedDay))
                  .toList();
        final golden = ofDay(goldenHours);
        final low = ofDay(lowHours);
        final now = DateTime.now();
        final isToday = sameDay(now, selectedDay);
        // First thing to show: an hour before now, else the first block, else 7h.
        // Bedtime is skipped: last night's sleep always starts the day.
        final firstAwake = items.where((b) => !b.fullWidth).firstOrNull;
        final anchorTop = isToday
            ? topOf(now.subtract(const Duration(hours: 1)))
            : firstAwake != null
            ? topOf(firstAwake.start.subtract(const Duration(minutes: 30)))
            : (7 - firstHour) * hourHeight;
        return SizedBox(
          height: height + AppSpacing.md,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                top: anchorTop,
                left: 0,
                child: SizedBox(key: scrollAnchor, width: 1, height: 1),
              ),
              // Golden hours (yellow) and dips (grey): striped bands across
              // the row, behind the events, plus a rail at the lane's edge
              for (final (windows, stripe, tint, rail) in [
                (
                  golden,
                  // 70 %: full yellow on a dark page looks like hazard tape
                  AppColors.yellow.withValues(alpha: 0.7),
                  AppColors.yellow.withValues(alpha: 0.12),
                  AppColors.yellow,
                ),
                (
                  low,
                  AppColors.ink.withValues(alpha: 0.10),
                  AppColors.ink.withValues(alpha: 0.03),
                  AppColors.disabled,
                ),
              ])
                for (final w in windows) ...[
                  Positioned(
                    top: topOf(w.start.toLocal()),
                    left: 0,
                    right: 0,
                    height: topOf(w.end.toLocal()) - topOf(w.start.toLocal()),
                    child: hatchBand(stripe, tint),
                  ),
                  Positioned(
                    top: topOf(w.start.toLocal()),
                    left: hourLabelWidth - 2,
                    width: 5,
                    height: topOf(w.end.toLocal()) - topOf(w.start.toLocal()),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: rail,
                        border: Border.all(color: AppColors.ink, width: 1.5),
                      ),
                    ),
                  ),
                ],
              // Hour lines + labels (0h–23h; the closing midnight line has no label)
              for (var h = firstHour; h <= lastHour; h++)
                Positioned(
                  top: (h - firstHour) * hourHeight,
                  left: 0,
                  right: 0,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: hourLabelWidth,
                        child: Transform.translate(
                          offset: const Offset(0, -9),
                          // A page-coloured pill under the hour, so the
                          // striped bands run around it instead of over it
                          child: h < lastHour
                              ? Align(
                                  alignment: Alignment.topLeft,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                      vertical: 1,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.cream,
                                      borderRadius: AppRadii.pillAll,
                                    ),
                                    child: Text(
                                      '${h}h',
                                      style: AppTypography.label,
                                    ),
                                  ),
                                )
                              : null,
                        ),
                      ),
                      Expanded(
                        child: Container(
                          height: 1,
                          color: AppColors.ink.withValues(alpha: 0.19),
                        ),
                      ),
                    ],
                  ),
                ),
              // Vertical time axis
              Positioned(
                top: 0,
                left: hourLabelWidth,
                child: Container(
                  width: 1,
                  height: height,
                  color: AppColors.ink.withValues(alpha: 0.19),
                ),
              ),
              if (loading) ...[
                for (final slot in skeletonSlots)
                  Positioned(
                    top: (slot.$1 - firstHour) * hourHeight,
                    left: hourLabelWidth + 4,
                    width: slot.$3 ? width - hourLabelWidth - 14 : laneWidth,
                    height: (slot.$2 - slot.$1) * hourHeight - 4,
                    child: skeleton(),
                  ),
              ],
              // Events and suggested blocks
              for (final b in items)
                // Blocks glide to a new place when the columns change
                AnimatedPositioned(
                  key: ValueKey('${b.event?.id ?? b.title}@${b.start}'),
                  duration: isDragged(b)
                      ? Duration.zero
                      : const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  top: blockTop(b.start, b.end),
                  left: hourLabelWidth + 4 + b.col * laneWidth / b.cols,
                  width: b.fullWidth
                      ? width - hourLabelWidth - 14
                      : laneWidth / b.cols - (b.cols > 1 ? 4 : 0),
                  height: blockHeight(b.start, b.end),
                  child: GestureDetector(
                    onTap: () => showBlock(b),
                    // Hold, then drag up or down; the time snaps to 15 min
                    onLongPressStart: canDrag(b) && !dropping
                        ? (_) {
                            HapticFeedback.mediumImpact();
                            dragDy.value = 0;
                            setState(() => dragging = b);
                          }
                        : null,
                    onLongPressMoveUpdate: canDrag(b)
                        ? (d) {
                            final before = dragSnapMinutes(dragDy.value);
                            dragDy.value = d.offsetFromOrigin.dy;
                            // A tick each time the snapped time changes
                            if (dragSnapMinutes(dragDy.value) != before) {
                              HapticFeedback.selectionClick();
                            }
                          }
                        : null,
                    onLongPressEnd: canDrag(b) ? (_) => dropBlock() : null,
                    child: isDragged(b)
                        ? ValueListenableBuilder<double>(
                            valueListenable: dragDy,
                            builder: (context, dy, _) => Transform.translate(
                              offset: Offset(0, dy),
                              child: dragPreview(b, dy),
                            ),
                          )
                        : eventBlock(b, blockHeight(b.start, b.end)),
                  ),
                ),
              // Now: a red line with a dot on the time axis (calendar apps' convention)
              if (isToday)
                Positioned(
                  top: topOf(now) - 5,
                  left: hourLabelWidth - 5,
                  right: 0,
                  height: 10,
                  child: IgnorePointer(
                    child: Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: AppColors.danger,
                            shape: BoxShape.circle,
                          ),
                        ),
                        Expanded(
                          child: Container(height: 2, color: AppColors.danger),
                        ),
                      ],
                    ),
                  ),
                ),
              // Deadlines: a line at the due time + a chip that opens the todo.
              // shortcut: two deadlines at the same minute overlap; fine until it happens.
              for (final d in deadlines) ...[
                Positioned(
                  top: topOf(d.start) - 1,
                  left: hourLabelWidth,
                  right: 0,
                  height: 2,
                  child: ColoredBox(color: AppColors.danger),
                ),
                Positioned(
                  top: (topOf(d.start) - 24).clamp(0.0, height),
                  right: 0,
                  child: GestureDetector(
                    onTap: () => showBlock(d),
                    child: deadlineChip(d, laneWidth * 0.75),
                  ),
                ),
              ],
              if (!loading && blocks.isEmpty)
                Positioned(
                  top: anchorTop + 12,
                  left: 36,
                  right: 12,
                  child: statusCard(
                    color: AppColors.yellow,
                    icon: Icons.edit_calendar_outlined,
                    title: 'Chưa có lịch hôm nay',
                    message: 'Nhập thời khóa biểu hoặc thêm todo để Recolly xếp lịch ôn tập cho bạn.',
                    button: 'Nhập thời khóa biểu',
                    onPressed: widget.onImportTimetable,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  // Save/cancel bar while a suggestion is shown.
  Widget scheduleBar(ScheduleSuggestion s) {
    final minutes = s.blocks
        .where((b) => picked.contains(b.index) && b.kind == EventKind.study)
        .fold<int>(
          0,
          (sum, b) => sum + b.endAt.difference(b.startAt).inMinutes,
        );
    return BrutalCard(
      color: AppColors.teal,
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Đề xuất: chọn ${picked.length}/${s.blocks.length} khối',
            style: AppTypography.subtitle,
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            '${minutes ~/ 60}h${two(minutes % 60)} ôn tập · '
            // Server ratio is for the whole suggestion, so only show it then
            '${picked.length == s.blocks.length ? '${(s.stats.goldenHourRatio * 100).round()}% trong giờ vàng. ' : ''}'
            'Chạm vào khối để bỏ chọn.',
            style: AppTypography.body,
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: BrutalButton(
                  label: 'Hủy',
                  color: AppColors.white,
                  onPressed: applying ? null : cancelSuggestion,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: BrutalButton(
                  label: applying ? 'Đang lưu...' : 'Lưu lịch',
                  onPressed: applying || picked.isEmpty ? null : applySchedule,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget unscheduledCard(List<UnscheduledTodo> items) {
    return BrutalCard(
      color: AppColors.coral,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Chưa xếp được ${items.length} việc',
            style: AppTypography.subtitle,
          ),
          const SizedBox(height: AppSpacing.xs),
          for (final u in items)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xxs),
              child: Text(
                '• ${todoTitles[u.todoId] ?? 'Một việc'}: '
                '${unscheduledReasons[u.reason] ?? u.reason}'
                '${u.missingMinutes != null ? ' (thiếu ${u.missingMinutes} phút)' : ''}',
                style: AppTypography.body,
              ),
            ),
        ],
      ),
    );
  }

  Widget skeleton() {
    return Container(
      decoration: BoxDecoration(
        color: skeletonColor,
        borderRadius: AppRadii.cardAll,
      ),
    );
  }

  // Shared look for empty / error states (Figma "Thẻ trạng thái")
  Widget statusCard({
    required Color color,
    required IconData icon,
    required String title,
    required String message,
    required String button,
    required VoidCallback? onPressed,
  }) {
    return BrutalCard(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: AppTheme.brutalBox(
              color: color,
              borderRadius: BorderRadius.circular(32),
            ),
            child: Icon(icon, size: 28, color: AppColors.ink),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppTypography.subtitle.copyWith(fontSize: 20),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTypography.body.copyWith(height: 1.3),
          ),
          const SizedBox(height: AppSpacing.md),
          BrutalButton(label: button, onPressed: onPressed),
        ],
      ),
    );
  }

  // Keeps a short block near midnight (drawn minBlockHeight tall) inside the grid.
  double blockTop(DateTime start, DateTime end) {
    final maxTop =
        (lastHour - firstHour) * hourHeight - blockHeight(start, end);
    final top = topOf(start);
    return top > maxTop ? maxTop : top;
  }

  double blockHeight(DateTime start, DateTime end) {
    final h = topOf(end) - topOf(start) - 4;
    return h < minBlockHeight ? minBlockHeight : h;
  }

  // Diagonal stripes over a light tint, ink edges top and bottom
  Widget hatchBand(Color stripe, Color tint) {
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: tint,
          border: Border.symmetric(
            horizontal: BorderSide(
              color: AppColors.ink.withValues(alpha: 0.5),
              width: 1.5,
            ),
          ),
        ),
        child: CustomPaint(painter: StripesPainter(stripe)),
      ),
    );
  }

  // Chips naming the selected day's golden and low windows (the stripes below)
  Widget bandLegend() {
    bool ofDay(BiorhythmWindow w) => sameDay(w.start.toLocal(), selectedDay);
    final chips = [
      for (final w in goldenHours.where(ofDay))
        bandLabel('☀ Giờ vàng', w, AppColors.yellow, textColor: onAccent),
      for (final w in lowHours.where(ofDay))
        bandLabel('Giờ trũng', w, AppColors.white),
    ];
    if (chips.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: Wrap(spacing: AppSpacing.xs, runSpacing: 4, children: chips),
    );
  }

  Widget bandLabel(
    String name,
    BiorhythmWindow w,
    Color color, {
    Color? textColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: AppTheme.brutalBox(
        color: color,
        borderRadius: AppRadii.pillAll,
        hasShadow: false,
      ),
      child: Text(
        '$name ${shortHour(w.start.toLocal())}–${shortHour(w.end.toLocal())}',
        style: AppTypography.label.copyWith(fontSize: 11, color: textColor),
      ),
    );
  }

  Widget deadlineChip(CalendarBlock d, double maxWidth) {
    return Container(
      constraints: BoxConstraints(maxWidth: maxWidth),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: AppTheme.brutalBox(
        color: AppColors.coral,
        borderRadius: AppRadii.pillAll,
        hasShadow: false,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.flag, size: 14, color: onAccent),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              '${d.title} · ${hhmm(d.start)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.label.copyWith(
                fontSize: 12,
                color: onAccent,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // The block while dragged: lifted, with its new start time on top
  Widget dragPreview(CalendarBlock b, double dy) {
    final start = b.start.add(Duration(minutes: dragSnapMinutes(dy)));
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: Opacity(
            opacity: 0.85,
            child: eventBlock(b, blockHeight(b.start, b.end)),
          ),
        ),
        Positioned(
          top: -14,
          left: 8,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: AppTheme.brutalBox(
              color: AppColors.yellow,
              borderRadius: AppRadii.pillAll,
              hasShadow: false,
            ),
            child: Text(
              hhmm(start),
              style: AppTypography.label.copyWith(
                fontSize: 12,
                color: onAccent,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget eventBlock(CalendarBlock b, double height) {
    return BrutalCard(
      color: b.color,
      borderStyle: b.suggested != null
          ? BrutalBorderStyle.dashed
          : BrutalBorderStyle.solid,
      // Narrow side-by-side columns keep the room for the title
      padding: EdgeInsets.symmetric(horizontal: b.cols > 2 ? 6 : 12),
      // A short block with a large system font is clipped at the bottom
      // instead of painting the "BOTTOM OVERFLOWED" stripes.
      child: Align(
        alignment: Alignment.centerLeft,
        child: SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          child: height < compactBlockHeight
              ? compactContent(b)
              : blockContent(b, height),
        ),
      ),
    );
  }

  Widget blockContent(CalendarBlock b, double height) {
    // A tall block wraps its title (up to 3 lines) instead of cutting it short
    final titleLines = ((height - 26) / 19).floor().clamp(1, 3);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (b.icon != null) ...[
              Icon(b.icon, size: 18, color: b.textColor),
              const SizedBox(width: AppSpacing.xs),
            ],
            Expanded(
              child: Text(
                b.title,
                maxLines: titleLines,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.body.copyWith(
                  color: b.textColor,
                  height: 1.2,
                ),
              ),
            ),
          ],
        ),
        Text(
          // Narrow column (overlapping events): start time only
          b.cols > 1 ? hhmm(b.start) : '${hhmm(b.start)} - ${hhmm(b.end)}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.label.copyWith(color: b.textColor),
        ),
      ],
    );
  }

  // Short block: title and start time on one line
  Widget compactContent(CalendarBlock b) {
    return Text(
      '${b.title} · ${hhmm(b.start)}',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: AppTypography.label.copyWith(color: b.textColor),
    );
  }
}

// 45° stripes, 2.5 px wide every 10 px, clipped to the band
class StripesPainter extends CustomPainter {
  StripesPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.5;
    canvas.clipRect(Offset.zero & size);
    for (var x = -size.height; x < size.width; x += 10) {
      canvas.drawLine(
        Offset(x, size.height),
        Offset(x + size.height, 0),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(StripesPainter old) => old.color != color;
}
