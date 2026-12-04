import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import 'todo_chip.dart';

/// Shared form controls for editing dates, times, durations and weekdays.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.xs, top: AppSpacing.md),
    child: Text(text, style: AppTypography.label),
  );
}

class PickBox extends StatelessWidget {
  const PickBox({
    super.key,
    required this.text,
    required this.icon,
    required this.onTap,
    this.compact = false,
  });

  final String text;
  final IconData icon;
  final VoidCallback? onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: AppRadii.inputAll,
    child: InputDecorator(
      decoration: InputDecoration(
        contentPadding: EdgeInsets.symmetric(
          horizontal: compact ? AppSpacing.sm : AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        suffixIcon: Icon(icon, size: compact ? 18 : 20),
        suffixIconConstraints: compact
            ? const BoxConstraints(minWidth: 32)
            : null,
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTypography.body,
      ),
    ),
  );
}

DateTime _dateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);

DateTime _firstDate(DateTime? initial) {
  final today = DateUtils.dateOnly(DateTime.now());
  final standard = DateTime(today.year - 1);
  return initial != null && initial.isBefore(standard)
      ? _dateOnly(initial)
      : standard;
}

DateTime _lastDate(DateTime? initial) {
  final today = DateUtils.dateOnly(DateTime.now());
  final standard = DateTime(today.year + 2, 12, 31);
  return initial != null && initial.isAfter(standard)
      ? _dateOnly(initial)
      : standard;
}

Future<DateTime?> pickEditDate(BuildContext context, {DateTime? initialDate}) {
  final now = DateUtils.dateOnly(DateTime.now());
  return showDatePicker(
    context: context,
    initialDate: initialDate == null ? now : _dateOnly(initialDate),
    firstDate: _firstDate(initialDate),
    lastDate: _lastDate(initialDate),
  );
}

Future<TimeOfDay?> pickEditTime(
  BuildContext context, {
  TimeOfDay? initialTime,
}) => showTimePicker(
  context: context,
  initialTime: initialTime ?? TimeOfDay.now(),
);

Future<DateTimeRange?> pickEditDateRange(
  BuildContext context, {
  required DateTime start,
  required DateTime end,
  String? helpText,
}) => showDateRangePicker(
  context: context,
  firstDate: _firstDate(start),
  lastDate: _lastDate(end),
  initialDateRange: DateTimeRange(start: _dateOnly(start), end: _dateOnly(end)),
  helpText: helpText,
);

class DateTimeField extends StatelessWidget {
  const DateTimeField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.clearLabel,
    this.dateLabel = 'Ngày',
    this.timeLabel = 'Giờ',
    this.defaultTime = const TimeOfDay(hour: 23, minute: 59),
  });

  final String label;
  final DateTime? value;
  final ValueChanged<DateTime?> onChanged;
  final String? clearLabel;
  final String dateLabel;
  final String timeLabel;
  final TimeOfDay defaultTime;

  static String _two(int n) => n.toString().padLeft(2, '0');

  Future<void> _pickDate(BuildContext context) async {
    final picked = await pickEditDate(context, initialDate: value);
    if (picked == null) return;
    final current =
        value ??
        DateTime(
          DateTime.now().year,
          DateTime.now().month,
          DateTime.now().day,
          defaultTime.hour,
          defaultTime.minute,
        );
    onChanged(
      DateTime(
        picked.year,
        picked.month,
        picked.day,
        current.hour,
        current.minute,
      ),
    );
  }

  Future<void> _pickTime(BuildContext context) async {
    final current =
        value ??
        DateTime(
          DateTime.now().year,
          DateTime.now().month,
          DateTime.now().day,
          defaultTime.hour,
          defaultTime.minute,
        );
    final picked = await pickEditTime(
      context,
      initialTime: TimeOfDay.fromDateTime(current),
    );
    if (picked == null) return;
    final date = value ?? DateUtils.dateOnly(DateTime.now());
    onChanged(
      DateTime(date.year, date.month, date.day, picked.hour, picked.minute),
    );
  }

  @override
  Widget build(BuildContext context) {
    final current = value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FieldLabel(label),
        Row(
          children: [
            Expanded(
              child: PickBox(
                text: current == null
                    ? dateLabel
                    : '${_two(current.day)}/${_two(current.month)}/${current.year}',
                icon: Icons.calendar_today_outlined,
                onTap: () => _pickDate(context),
                compact: true,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: PickBox(
                text: current == null
                    ? timeLabel
                    : '${_two(current.hour)}:${_two(current.minute)}',
                icon: Icons.schedule,
                onTap: () => _pickTime(context),
                compact: true,
              ),
            ),
          ],
        ),
        if (current != null && clearLabel != null)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => onChanged(null),
              child: Text(clearLabel!),
            ),
          ),
      ],
    );
  }
}

class MinutesField extends StatefulWidget {
  const MinutesField({super.key, required this.value, required this.onChanged});
  final int? value;
  final ValueChanged<int?> onChanged;

  @override
  State<MinutesField> createState() => _MinutesFieldState();
}

class _MinutesFieldState extends State<MinutesField> {
  late final TextEditingController controller = TextEditingController(
    text: widget.value?.toString() ?? '',
  );

  @override
  void didUpdateWidget(covariant MinutesField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value &&
        int.tryParse(controller.text) != widget.value) {
      controller.text = widget.value?.toString() ?? '';
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      FieldLabel('Thời gian làm (phút)'),
      Wrap(
        spacing: AppSpacing.xs,
        runSpacing: AppSpacing.xs,
        children: [
          for (final minutes in const [15, 30, 60, 90, 120])
            TodoChip(
              label: '$minutes phút',
              selected: widget.value == minutes,
              onTap: () {
                controller.text = '$minutes';
                widget.onChanged(minutes);
              },
            ),
        ],
      ),
      const SizedBox(height: AppSpacing.xs),
      TextField(
        controller: controller,
        keyboardType: TextInputType.number,
        decoration: const InputDecoration(labelText: 'Hoặc nhập số phút'),
        onChanged: (text) => widget.onChanged(int.tryParse(text.trim())),
      ),
    ],
  );
}

class WeekdayChips extends StatelessWidget {
  const WeekdayChips({
    super.key,
    required this.selected,
    required this.onChanged,
  });
  final Set<int> selected;
  final ValueChanged<Set<int>> onChanged;

  static const names = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: AppSpacing.xs,
    runSpacing: AppSpacing.xs,
    children: [
      for (var day = 1; day <= 7; day++)
        TodoChip(
          label: names[day - 1],
          selected: selected.contains(day),
          onTap: () {
            final next = {...selected};
            if (!next.add(day)) next.remove(day);
            onChanged(next);
          },
        ),
    ],
  );
}
