import 'package:client/core/di/repository_scope.dart';
import 'package:client/data/data.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../widgets/widgets.dart';
import '../../widgets/edit_fields.dart';
import 'todo_list_page.dart'
    show TopBar, categoryName, priorityName, priorityColor;

// Figma "Việc cần làm – Thêm / Sửa" (308:150).
// Create (todo == null, can be prefilled from a voice draft) or edit.
// Pops `true` when something changed.
class TodoFormPage extends StatefulWidget {
  const TodoFormPage({super.key, this.todo, this.draft, this.badge});

  final Todo? todo;
  final TodoDraft? draft;

  // "2 / 2" when coming from the voice screen
  final String? badge;

  @override
  State<TodoFormPage> createState() => _TodoFormPageState();
}

class _TodoFormPageState extends State<TodoFormPage> {
  final titleCtrl = TextEditingController();
  TodoCategory category = TodoCategory.study;
  Priority priority = Priority.medium;
  DateTime? date;
  TimeOfDay time = const TimeOfDay(hour: 23, minute: 59);
  String? description;
  int? difficulty;
  bool saving = false;

  bool get isEdit => widget.todo != null;

  @override
  void initState() {
    super.initState();
    final t = widget.todo;
    final d = widget.draft;
    if (t != null) {
      fill(t.title, t.category, t.priority, t.deadlineAt, t.estimatedMinutes);
      description = t.description;
      difficulty = t.difficulty;
    } else if (d != null) {
      fill(d.title, d.category, d.priority, d.deadlineAt, d.estimatedMinutes);
      description = d.description;
      difficulty = d.difficulty;
    }
  }

  void fill(
    String title,
    TodoCategory c,
    Priority p,
    DateTime? deadline,
    int? minutes,
  ) {
    titleCtrl.text = title;
    minutesValue = minutes;
    category = c;
    priority = p;
    final local = deadline?.toLocal();
    if (local != null) {
      date = DateTime(local.year, local.month, local.day);
      time = TimeOfDay.fromDateTime(local);
    }
  }

  @override
  void dispose() {
    titleCtrl.dispose();
    super.dispose();
  }

  DateTime? get deadline => date == null
      ? null
      : DateTime(date!.year, date!.month, date!.day, time.hour, time.minute);

  Future<void> save() async {
    final title = titleCtrl.text.trim();
    if (title.isEmpty) {
      showError('Nhập tên việc trước nhé');
      return;
    }
    final minutes = int.tryParse(minutesValue?.toString() ?? '');

    setState(() => saving = true);
    final repo = RepositoryScope.of(context).todos;
    try {
      if (isEdit) {
        await repo.updateTodo(
          widget.todo!.id,
          TodoUpdate(
            title: title,
            category: category,
            priority: priority,
            deadlineAt: Nullable(deadline),
            estimatedMinutes: Nullable(minutes),
            difficulty: Nullable(difficulty),
            description: Nullable(widget.todo!.description),
          ),
        );
      } else {
        await repo.createTodo(
          TodoCreate(
            title: title,
            description: description,
            category: category,
            priority: priority,
            deadlineAt: deadline,
            estimatedMinutes: minutes,
            difficulty: difficulty,
          ),
        );
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      setState(() => saving = false);
      showError('Không lưu được, thử lại nhé');
    }
  }

  Future<void> delete() async {
    setState(() => saving = true);
    try {
      await RepositoryScope.of(context).todos.deleteTodo(widget.todo!.id);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      setState(() => saving = false);
      showError('Không xóa được, thử lại nhé');
    }
  }

  void showError(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  int? minutesValue;

  @override
  Widget build(BuildContext context) {
    final d = date;
    final deadlineValue = d == null
        ? null
        : DateTime(d.year, d.month, d.day, time.hour, time.minute);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.xs,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          children: [
            TopBar(badge: widget.badge),
            const SizedBox(height: AppSpacing.lg),
            Text(
              isEdit ? 'Sửa việc cần làm' : 'Thêm việc cần làm',
              style: AppTypography.title,
            ),
            const FieldLabel('Tên việc'),
            TextField(controller: titleCtrl),
            const FieldLabel('Loại'),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final c in TodoCategory.values)
                  TodoChip(
                    label: categoryName(c),
                    selected: category == c,
                    onTap: () => setState(() => category = c),
                  ),
              ],
            ),
            const FieldLabel('Mức ưu tiên'),
            Wrap(
              spacing: AppSpacing.xs,
              children: [
                for (final p in Priority.values)
                  TodoChip(
                    label: priorityName(p),
                    selected: priority == p,
                    selectedColor: priorityColor(p),
                    onTap: () => setState(() => priority = p),
                  ),
              ],
            ),
            DateTimeField(
              label: 'Hạn chót',
              value: deadlineValue,
              clearLabel: 'Bỏ hạn',
              onChanged: (value) => setState(() {
                date = value == null ? null : DateUtils.dateOnly(value);
                if (value != null) time = TimeOfDay.fromDateTime(value);
              }),
            ),
            MinutesField(
              value: minutesValue,
              onChanged: (value) => setState(() => minutesValue = value),
            ),
            const FieldLabel('Độ khó'),
            Wrap(
              spacing: AppSpacing.xs,
              children: [
                for (var level = 1; level <= 5; level++)
                  TodoChip(
                    label: '$level',
                    selected: difficulty == level,
                    onTap: () => setState(() => difficulty = level),
                  ),
              ],
            ),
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
            if (isEdit) ...[
              const SizedBox(height: AppSpacing.md),
              BrutalButton(
                label: 'Xóa việc này',
                icon: Icons.delete_outline,
                leadingIcon: true,
                color: AppColors.coral,
                onPressed: saving ? null : delete,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
