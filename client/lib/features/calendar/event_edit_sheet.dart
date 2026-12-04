import 'package:client/data/data.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../widgets/widgets.dart';
import '../../widgets/edit_fields.dart';

/// Editor for one event or a single expanded occurrence of a recurring event.
class EventEditSheet extends StatefulWidget {
  const EventEditSheet({
    super.key,
    required this.event,
    required this.repo,
    this.occurrenceStart,
    this.limitedFields = false,
  });

  final CalendarEvent event;
  final EventRepository repo;
  final DateTime? occurrenceStart;
  final bool limitedFields;

  static Future<CalendarEvent?> show(
    BuildContext context, {
    required CalendarEvent event,
    required EventRepository repo,
    DateTime? occurrenceStart,
    bool limitedFields = false,
  }) => showModalBottomSheet<CalendarEvent>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.cream,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      side: AppBorders.side,
    ),
    builder: (_) => EventEditSheet(
      event: event,
      repo: repo,
      occurrenceStart: occurrenceStart,
      limitedFields: limitedFields,
    ),
  );

  @override
  State<EventEditSheet> createState() => _EventEditSheetState();
}

class _EventEditSheetState extends State<EventEditSheet> {
  late final TextEditingController title = TextEditingController(
    text: widget.event.title,
  );
  late final TextEditingController location = TextEditingController(
    text: widget.event.location ?? '',
  );
  late final TextEditingController note = TextEditingController(
    text: widget.event.description ?? '',
  );
  late DateTime start = widget.event.startAt.toLocal();
  late DateTime end = widget.event.endAt.toLocal();
  bool saving = false;
  String? error;

  @override
  void dispose() {
    title.dispose();
    location.dispose();
    note.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (title.text.trim().isEmpty && !widget.limitedFields) {
      setState(() => error = 'Nhập tên sự kiện trước nhé');
      return;
    }
    if (!end.isAfter(start)) {
      setState(() => error = 'Giờ kết thúc phải sau giờ bắt đầu');
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    try {
      final saved = await widget.repo.updateEvent(
        widget.event.id,
        EventUpdate(
          title: widget.limitedFields ? null : title.text.trim(),
          startAt: start,
          endAt: end,
          location: Nullable(
            location.text.trim().isEmpty ? null : location.text.trim(),
          ),
          description: widget.limitedFields
              ? null
              : Nullable(note.text.trim().isEmpty ? null : note.text.trim()),
          occurrenceStart: widget.occurrenceStart,
        ),
      );
      if (mounted) Navigator.pop(context, saved);
    } catch (_) {
      if (mounted) {
        setState(() {
          saving = false;
          error = 'Không lưu được, thử lại nhé.';
        });
      }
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
                decoration: const BoxDecoration(
                  color: AppColors.ink,
                  borderRadius: AppRadii.pillAll,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              widget.occurrenceStart == null ? 'Sửa sự kiện' : 'Sửa buổi này',
              style: AppTypography.title,
            ),
            if (!widget.limitedFields) ...[
              const FieldLabel('Tên sự kiện'),
              TextField(controller: title),
            ],
            DateTimeField(
              label: 'Bắt đầu',
              value: start,
              onChanged: (value) {
                if (value != null) setState(() => start = value);
              },
            ),
            DateTimeField(
              label: 'Kết thúc',
              value: end,
              onChanged: (value) {
                if (value != null) setState(() => end = value);
              },
            ),
            const FieldLabel('Địa điểm'),
            TextField(
              controller: location,
              decoration: const InputDecoration(hintText: 'Thêm địa điểm'),
            ),
            if (!widget.limitedFields) ...[
              const FieldLabel('Ghi chú'),
              TextField(controller: note, minLines: 2, maxLines: 5),
            ],
            if (error != null) ...[
              const SizedBox(height: AppSpacing.sm),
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
                    onPressed: saving ? null : () => Navigator.pop(context),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: BrutalButton(
                    label: saving ? 'Đang lưu...' : 'Lưu',
                    onPressed: saving ? null : save,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
