import 'package:client/core/di/repository_scope.dart';
import 'package:client/data/data.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../widgets/widgets.dart';
import '../todo/todo_form_page.dart';
import '../timetable/edit_subject_sheet.dart';
import 'event_edit_sheet.dart';

// R58: event detail bottom sheet over the week calendar
// (Figma "Chi tiết sự kiện" 12:2080).
// Event editing is dispatched by type: linked todos use the todo form, classes
// can edit one occurrence or the whole term, and other recurring events offer
// one occurrence or the entire series.
// show() returns 'moved', 'edited' or 'deleted' when something changed.

class EventDetailSheet extends StatefulWidget {
  const EventDetailSheet({
    super.key,
    required this.event,
    required this.repo,
    this.golden = false,
  });

  final CalendarEvent event;
  final EventRepository repo;

  // Event overlaps a golden-hour window of that day
  final bool golden;

  static Future<String?> show(
    BuildContext context, {
    required CalendarEvent event,
    required EventRepository repo,
    bool golden = false,
  }) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: AppColors.scrim.withValues(alpha: 0.22),
      builder: (_) =>
          EventDetailSheet(event: event, repo: repo, golden: golden),
    );
  }

  @override
  State<EventDetailSheet> createState() => _EventDetailSheetState();
}

class _EventDetailSheetState extends State<EventDetailSheet> {
  bool busy = false;

  CalendarEvent get event => widget.event;

  bool get isClass =>
      event.kind == EventKind.classSession && event.subjectId != null;

  bool get isRecurring => event.rrule != null || event.occurrenceStart != null;
  // Every event can be edited: a class session moved on its own (kind class,
  // no subject) is a one-off event and opens the plain event editor.
  bool get canEdit => true;

  static String two(int n) => n.toString().padLeft(2, '0');

  static String hhmm(DateTime d) => '${two(d.hour)}:${two(d.minute)}';

  static const weekdayLongNames = [
    'Thứ Hai',
    'Thứ Ba',
    'Thứ Tư',
    'Thứ Năm',
    'Thứ Sáu',
    'Thứ Bảy',
    'Chủ Nhật',
  ];

  // Source tag text + color
  (String, Color) sourceTag() => switch (event.source) {
    EventSource.scheduler => ('Do AI xếp', AppColors.green),
    EventSource.ocr => ('Thời khóa biểu', AppColors.white),
    EventSource.google => ('Google Calendar', AppColors.teal),
    EventSource.manual => ('Tự thêm', AppColors.white),
  };

  void showSnack(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<bool?> chooseScope({required bool classEvent}) => showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(classEvent ? 'Sửa tiết học' : 'Sửa sự kiện lặp'),
      content: const Text('Bạn muốn áp dụng thay đổi cho đâu?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, null),
          child: const Text('Hủy'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Chỉ buổi này'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(classEvent ? 'Cả học kỳ' : 'Cả chuỗi'),
        ),
      ],
    ),
  );

  Future<void> edit() async {
    if (event.todoId != null) {
      await editTodo();
      return;
    }
    var onlyOccurrence = false;
    if (isRecurring) {
      final scope = await chooseScope(classEvent: isClass);
      if (scope == null || !mounted) return;
      onlyOccurrence = scope;
    }
    if (isClass && !onlyOccurrence) {
      await editSubject();
      return;
    }
    var sourceEvent = event;
    if (isRecurring && !onlyOccurrence) {
      setState(() => busy = true);
      try {
        sourceEvent = await widget.repo.getEvent(event.id);
      } catch (_) {
        if (!mounted) return;
        setState(() => busy = false);
        showSnack('Không tải được chuỗi sự kiện, thử lại nhé.');
        return;
      }
      if (!mounted) return;
      setState(() => busy = false);
    }
    final saved = await EventEditSheet.show(
      context,
      event: sourceEvent,
      repo: widget.repo,
      occurrenceStart: onlyOccurrence
          ? (event.occurrenceStart ?? event.startAt)
          : null,
      limitedFields: isClass,
    );
    if (saved == null || !mounted) return;
    final clash = saved.googleClashes.firstOrNull;
    if (clash != null && !await keepDespiteClash(clash)) return;
    if (mounted) Navigator.pop(context, 'edited');
  }

  Future<void> editTodo() async {
    setState(() => busy = true);
    try {
      final todo = await RepositoryScope.of(context).todos
          .getTodo(event.todoId!);
      if (!mounted) return;
      setState(() => busy = false);
      final changed = await Navigator.push<bool>(
        context,
        MaterialPageRoute(builder: (_) => TodoFormPage(todo: todo)),
      );
      if (changed == true && mounted) Navigator.pop(context, 'edited');
    } catch (_) {
      if (!mounted) return;
      setState(() => busy = false);
      showSnack('Không tải được việc cần làm, thử lại nhé.');
    }
  }

  // The new time overlaps a busy time on the user's Google calendar: ask
  Future<bool> keepDespiteClash(Clash clash) async {
    String hm(DateTime t) =>
        '${t.toLocal().hour.toString().padLeft(2, '0')}:'
        '${t.toLocal().minute.toString().padLeft(2, '0')}';
    final keep = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Trùng giờ với lịch Google'),
        content: Text(
          'Giờ mới trùng "${clash.title}" (${hm(clash.startAt)}–${hm(clash.endAt)}) '
          'trên Google Calendar của bạn.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Chọn giờ khác'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Vẫn giữ'),
          ),
        ],
      ),
    );
    return keep ?? true;
  }

  // Class session: edit its subject (whole term) in the "Sửa môn học" sheet.
  Future<void> editSubject() async {
    final repo = RepositoryScope.of(context).timetable;
    setState(() => busy = true);
    Subject? subject;
    try {
      final list = await repo.listSubjects();
      subject = list.where((s) => s.id == event.subjectId).firstOrNull;
    } catch (e) {
      // handled below
    }
    if (!mounted) return;
    setState(() => busy = false);
    if (subject == null) {
      showSnack('Không tải được môn học, thử lại nhé.');
      return;
    }
    final result = await showEditSubjectSheet(
      context,
      SubjectDraft(
        name: subject.name,
        code: subject.code,
        room: subject.room,
        lecturer: subject.lecturer,
        dayOfWeek: subject.dayOfWeek,
        startTime: subject.startTime,
        endTime: subject.endTime,
        startDate: subject.startDate,
        endDate: subject.endDate,
        color: subject.color,
      ),
      wholeTerm: true,
    );
    if (!mounted || result == null) return;
    if (result == EditSubjectSheet.delete) {
      await delete(scopeResolved: true);
      return;
    }
    if (result is! SubjectDraft) return;
    setState(() => busy = true);
    try {
      await repo.updateSubject(
        subject.id,
        SubjectUpdate(
          name: result.name,
          room: Nullable(result.room),
          dayOfWeek: result.dayOfWeek,
          startTime: result.startTime,
          endTime: result.endTime,
          startDate: result.startDate,
          endDate: result.endDate,
        ),
      );
      if (!mounted) return;
      Navigator.pop(context, 'edited');
    } catch (e) {
      if (!mounted) return;
      setState(() => busy = false);
      showSnack('Không lưu được, thử lại nhé.');
    }
  }

  Future<void> delete({bool scopeResolved = false}) async {
    var onlyOccurrence = false;
    if (isRecurring && !scopeResolved) {
      final scope = await chooseScope(classEvent: isClass);
      if (scope == null || !mounted) return;
      onlyOccurrence = scope;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          isClass && !onlyOccurrence
              ? 'Xóa môn này khỏi cả học kỳ?'
              : onlyOccurrence
              ? 'Xóa buổi này?'
              : 'Xóa sự kiện này?',
        ),
        content: Text(event.title),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Huỷ'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => busy = true);
    try {
      if (isClass && !onlyOccurrence) {
        await RepositoryScope.of(context).timetable
            .deleteSubject(event.subjectId!);
      } else {
        await widget.repo.deleteEvent(
          event.id,
          occurrenceStart: onlyOccurrence
              ? (event.occurrenceStart ?? event.startAt)
              : null,
        );
      }
      if (!mounted) return;
      Navigator.pop(context, 'deleted');
    } catch (e) {
      if (!mounted) return;
      setState(() => busy = false);
      showSnack('Không xóa được, thử lại nhé.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final start = event.startAt.toLocal();
    final end = event.endAt.toLocal();
    final (sourceText, sourceColor) = sourceTag();
    return Container(
      width: double.infinity,
      decoration: AppTheme.brutalBox(
        color: AppColors.cream,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Drag handle
              Center(
                child: Container(
                  width: 48,
                  height: 5,
                  decoration: BoxDecoration(
                    color: AppColors.ink,
                    borderRadius: AppRadii.pillAll,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(event.title, style: AppTypography.title),
              const SizedBox(height: AppSpacing.sm),
              infoRow(
                Icons.schedule,
                '${hhmm(start)} - ${hhmm(end)}, '
                '${weekdayLongNames[start.weekday - 1]}',
              ),
              if (event.location != null) ...[
                const SizedBox(height: AppSpacing.xs),
                infoRow(Icons.place_outlined, 'Phòng ${event.location}'),
              ],
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: 10,
                runSpacing: AppSpacing.sm,
                children: [
                  tag(sourceText, sourceColor),
                  if (widget.golden) tag('Giờ vàng', AppColors.yellow),
                  if (event.rrule != null) tag('Hằng tuần', AppColors.white),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Text('Ghi chú', style: AppTypography.label),
              const SizedBox(height: AppSpacing.xs),
              Container(
                width: double.infinity,
                constraints: const BoxConstraints(minHeight: 80),
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: AppTheme.brutalBox(
                  color: AppColors.white,
                  borderRadius: AppRadii.cardAll,
                ),
                child: Text(
                  event.description ?? 'Chưa có ghi chú',
                  style: AppTypography.body.copyWith(
                    height: 1.4,
                    color: event.description == null
                        ? AppColors.inkMuted
                        : AppColors.ink,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              if (canEdit)
                Row(
                  children: [
                    Expanded(
                      child: BrutalButton(
                        label: 'Sửa',
                        icon: Icons.edit_outlined,
                        leadingIcon: true,
                        color: AppColors.white,
                        onPressed: busy ? null : edit,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: BrutalButton(
                        label: 'Xóa',
                        icon: Icons.delete_outline,
                        leadingIcon: true,
                        color: AppColors.coral,
                        onPressed: busy ? null : delete,
                      ),
                    ),
                  ],
                )
              else
                Text(
                  'Sự kiện này chưa thể sửa ở đây.',
                  style: AppTypography.label.copyWith(
                    color: AppColors.inkMuted,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget infoRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 20, color: AppColors.ink),
        const SizedBox(width: AppSpacing.xs),
        Expanded(child: Text(text, style: AppTypography.body)),
      ],
    );
  }

  // Pill tag with hard shadow (Figma "Nhãn sự kiện")
  Widget tag(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: AppTheme.brutalBox(
        color: color,
        borderRadius: AppRadii.pillAll,
      ),
      child: OnColor(
        color: color,
        child: Text(text, style: AppTypography.label),
      ),
    );
  }
}
