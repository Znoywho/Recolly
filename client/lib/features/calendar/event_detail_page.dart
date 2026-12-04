import 'package:client/core/di/repository_scope.dart';
import 'package:client/data/data.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../widgets/widgets.dart';
import '../timetable/edit_subject_sheet.dart';

// R58: event detail bottom sheet over the week calendar
// (Figma "Chi tiết sự kiện" 12:2080).
// "Sửa" moves the event to a new day/start time (same length), "Xóa" deletes it.
// Class sessions open "Sửa môn học" and change the subject for the whole term.
// Other repeating events are view only (the API edits the whole series).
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
      barrierColor: AppColors.ink.withValues(alpha: 0.22),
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

  bool get canEdit =>
      isClass || (event.kind != EventKind.classSession && event.rrule == null);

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

  // Pick a new day + start time, keep the same length.
  Future<void> move() async {
    final start = event.startAt.toLocal();
    final length = event.endAt.difference(event.startAt);
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: start,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 2),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(start),
    );
    if (time == null || !mounted) return;
    final newStart = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    setState(() => busy = true);
    try {
      final saved = await widget.repo.updateEvent(
        event.id,
        EventUpdate(startAt: newStart, endAt: newStart.add(length)),
      );
      if (!mounted) return;
      final clash = saved.googleClashes.firstOrNull;
      if (clash != null && !await keepDespiteClash(clash)) {
        setState(() => busy = false);
        return; // saved; the user picks another time with "Dời giờ" again
      }
      if (!mounted) return;
      Navigator.pop(context, 'moved');
    } catch (e) {
      if (!mounted) return;
      setState(() => busy = false);
      showSnack('Không dời được, thử lại nhé.');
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
      delete();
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

  Future<void> delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          isClass ? 'Xóa môn này khỏi cả học kỳ?' : 'Xóa sự kiện này?',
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
      if (isClass) {
        await RepositoryScope.of(context).timetable
            .deleteSubject(event.subjectId!);
      } else {
        await widget.repo.deleteEvent(event.id);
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
                  decoration: const BoxDecoration(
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
              const Text('Ghi chú', style: AppTypography.label),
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
                        onPressed: busy ? null : (isClass ? editSubject : move),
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
                  event.kind == EventKind.classSession
                      ? 'Tiết học sửa trong thời khóa biểu nhé.'
                      : 'Sự kiện lặp lại chưa sửa được ở đây.',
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
      child: Text(text, style: AppTypography.label),
    );
  }
}
