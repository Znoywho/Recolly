import 'package:client/data/data.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../widgets/widgets.dart';
import '../../widgets/edit_fields.dart';

// R14: "Sửa môn học" bottom sheet.
// Pops with the edited SubjectDraft, or EditSubjectSheet.delete.

const dayNames = [
  'Thứ Hai',
  'Thứ Ba',
  'Thứ Tư',
  'Thứ Năm',
  'Thứ Sáu',
  'Thứ Bảy',
  'Chủ Nhật',
];

// 1 = Monday ... 7 = Sunday
String dayName(int day) => dayNames[day - 1];

String two(int n) => n.toString().padLeft(2, '0');

String dateText(DateTime d) => '${two(d.day)}/${two(d.month)}/${d.year}';

Future<Object?> showEditSubjectSheet(
  BuildContext context,
  SubjectDraft subject, {
  bool isNew = false,
  bool wholeTerm = false,
  bool multiDay = false,
}) {
  return showModalBottomSheet<Object>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.cream,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      side: AppBorders.side,
    ),
    builder: (_) => EditSubjectSheet(
      subject: subject,
      isNew: isNew,
      wholeTerm: wholeTerm,
      multiDay: multiDay,
    ),
  );
}

class EditSubjectSheet extends StatefulWidget {
  const EditSubjectSheet({
    super.key,
    required this.subject,
    this.isNew = false,
    this.wholeTerm = false,
    this.multiDay = false,
  });

  static const delete = 'delete';

  final SubjectDraft subject;
  final bool isNew;

  // Editing a saved subject: changes apply to every week of the term
  final bool wholeTerm;
  final bool multiDay;

  @override
  State<EditSubjectSheet> createState() => _EditSubjectSheetState();
}

class _EditSubjectSheetState extends State<EditSubjectSheet> {
  final nameCtrl = TextEditingController();
  final roomCtrl = TextEditingController();
  late int day;
  late Set<int> days;
  late ClockTime start;
  late ClockTime end;
  late DateTime startDate;
  late DateTime endDate;
  String? error;

  @override
  void initState() {
    super.initState();
    final s = widget.subject;
    nameCtrl.text = s.name;
    roomCtrl.text = s.room ?? '';
    day = s.dayOfWeek;
    days = {s.dayOfWeek};
    start = s.startTime;
    end = s.endTime;
    startDate = s.startDate;
    endDate = s.endDate;
  }

  @override
  void dispose() {
    nameCtrl.dispose();
    roomCtrl.dispose();
    super.dispose();
  }

  Future<void> pickTime(bool isStart) async {
    final old = isStart ? start : end;
    final t = await pickEditTime(
      context,
      initialTime: TimeOfDay(hour: old.hour, minute: old.minute),
    );
    if (t == null) return;
    setState(() {
      if (isStart) {
        start = ClockTime(t.hour, t.minute);
      } else {
        end = ClockTime(t.hour, t.minute);
      }
    });
  }

  Future<void> pickRange() async {
    final range = await pickEditDateRange(
      context,
      start: startDate,
      end: endDate,
      helpText: 'Học kỳ từ ngày nào đến ngày nào?',
    );
    if (range == null) return;
    setState(() {
      startDate = range.start;
      endDate = range.end;
    });
  }

  void save() {
    final name = nameCtrl.text.trim();
    String? msg;
    if (name.isEmpty) {
      msg = 'Nhập tên môn trước nhé';
    } else if (end.compareTo(start) <= 0) {
      msg = 'Giờ kết thúc phải sau giờ bắt đầu';
    } else if (endDate.isBefore(startDate)) {
      msg = 'Ngày kết thúc phải sau ngày bắt đầu';
    }
    // Show the error inside the sheet (a SnackBar is hidden behind it)
    if (msg != null) {
      setState(() => error = msg);
      return;
    }

    final room = roomCtrl.text.trim();
    final old = widget.subject;
    // confidence is dropped: the user checked this row
    final drafts = [
      for (final selectedDay
          in (widget.multiDay ? days : {day}).toList()..sort())
        SubjectDraft(
          name: name,
          code: old.code,
          room: room.isEmpty ? null : room,
          lecturer: old.lecturer,
          dayOfWeek: selectedDay,
          startTime: start,
          endTime: end,
          startDate: startDate,
          endDate: endDate,
          color: old.color,
        ),
    ];
    if (widget.multiDay) {
      if (days.isEmpty) {
        setState(() => error = 'Chọn ít nhất một thứ');
        return;
      }
      Navigator.pop(context, drafts);
    } else {
      Navigator.pop(context, drafts.first);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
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
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.isNew ? 'Thêm môn học' : 'Sửa môn học',
                    style: AppTypography.title,
                  ),
                ),
                Container(
                  width: 44,
                  height: 44,
                  decoration: AppTheme.brutalBox(
                    color: AppColors.yellow,
                    borderRadius: AppRadii.pillAll,
                  ),
                  child: OnColor(
                    color: AppColors.yellow,
                    child: const Icon(Icons.edit_outlined, size: 20),
                  ),
                ),
              ],
            ),
            if (widget.wholeTerm) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Thay đổi sẽ áp dụng cho cả học kỳ.',
                style: AppTypography.label.copyWith(color: AppColors.inkMuted),
              ),
            ],
            const FieldLabel('Tên môn'),
            TextField(controller: nameCtrl),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const FieldLabel('Phòng'),
                      TextField(controller: roomCtrl),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      FieldLabel(widget.multiDay ? 'Thứ (chọn nhiều)' : 'Thứ'),
                      if (widget.multiDay)
                        WeekdayChips(
                          selected: days,
                          onChanged: (next) => setState(() => days = next),
                        )
                      else
                        DropdownButton<int>(
                          value: day,
                          isExpanded: true,
                          items: [
                            for (var d = 1; d <= 7; d++)
                              DropdownMenuItem(
                                value: d,
                                child: Text(dayName(d)),
                              ),
                          ],
                          onChanged: (v) {
                            if (v != null) setState(() => day = v);
                          },
                        ),
                    ],
                  ),
                ),
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const FieldLabel('Giờ bắt đầu'),
                      PickBox(
                        text: start.toJson(),
                        icon: Icons.schedule,
                        onTap: () => pickTime(true),
                        compact: true,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const FieldLabel('Giờ kết thúc'),
                      PickBox(
                        text: end.toJson(),
                        icon: Icons.schedule,
                        onTap: () => pickTime(false),
                        compact: true,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            FieldLabel(
              widget.wholeTerm ? 'Khoảng học kỳ' : 'Ngày bắt đầu và kết thúc',
            ),
            PickBox(
              text: '${dateText(startDate)} → ${dateText(endDate)}',
              icon: Icons.date_range,
              onTap: pickRange,
              compact: true,
            ),
            if (error != null) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                error!,
                style: AppTypography.label.copyWith(color: AppColors.danger),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: BrutalButton(
                    label: 'Hủy',
                    color: AppColors.white,
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: BrutalButton(label: 'Lưu', onPressed: save),
                ),
              ],
            ),
            if (!widget.isNew) ...[
              const SizedBox(height: AppSpacing.md),
              BrutalButton(
                label: 'Xóa môn này',
                icon: Icons.delete_outline,
                leadingIcon: true,
                color: AppColors.coral,
                onPressed: () =>
                    Navigator.pop(context, EditSubjectSheet.delete),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
