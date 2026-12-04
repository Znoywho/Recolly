import 'package:client/data/data.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

enum NotificationCategory {
  sleep('Giấc ngủ', Icons.bedtime_outlined),
  deadline('Deadline', Icons.schedule_rounded),
  study('Học tập', Icons.star_outline_rounded);

  const NotificationCategory(this.label, this.icon);

  final String label;
  final IconData icon;

  Color get color => switch (this) {
    sleep => AppColors.teal,
    deadline => AppColors.coral,
    study => AppColors.green,
  };
}

class AppNotification {
  const AppNotification({
    required this.category,
    required this.title,
    required this.time,
    required this.message,
  });

  final NotificationCategory category;
  final String title;
  final DateTime time;
  final String message;
}

class NotificationsData {
  const NotificationsData({required this.notifications, this.chronotype});

  final List<AppNotification> notifications;

  /// The user's animal, shown as the mascot giving each reminder.
  /// `null` before onboarding.
  final Chronotype? chronotype;

  static Future<NotificationsData> load(AppRepositories repositories) async {
    final overview = repositories.home.getOverview();
    final settings = _orNull(repositories.reminders.getSettings());
    final profile = _orNull(repositories.sleep.getHealthProfile());
    return NotificationsData.from(
      overview: await overview,
      settings: await settings,
      chronotype: (await profile)?.chronotype,
    );
  }

  factory NotificationsData.from({
    required HomeOverview overview,
    ReminderSettings? settings,
    Chronotype? chronotype,
  }) {
    final now = overview.now.time;
    final tonight = overview.tonight;
    final studySessions = overview.todayEvents
        .where((event) => event.kind == EventKind.study)
        .toList();
    final finishedSessions = studySessions
        .where((event) => !event.endAt.isAfter(now))
        .toList();
    final notifications = <AppNotification>[
      if (tonight != null && (settings?.bedtimeReminderEnabled ?? true))
        AppNotification(
          category: NotificationCategory.sleep,
          title: 'Đến giờ đi ngủ rồi',
          time: tonight.recommendedSleepAt,
          message: 'Tạm gác việc học, nghỉ ngơi thôi.',
        ),
      if (settings?.deadlineReminderEnabled ?? true)
        for (final todo in overview.upcomingTodos)
          if (todo.status != TodoStatus.done &&
              todo.deadlineAt != null &&
              todo.deadlineAt!.isAfter(now))
            AppNotification(
              category: NotificationCategory.deadline,
              title:
                  '${todo.title} hết hạn sau '
                  '${remainingLabel(todo.deadlineAt!.difference(now))}',
              time: todo.deadlineAt!,
              message: 'Nhớ kiểm tra bài trước khi nộp nhé.',
            ),
      if (studySessions.isNotEmpty)
        AppNotification(
          category: NotificationCategory.study,
          title:
              'Bạn đã hoàn thành ${finishedSessions.length}/'
              '${studySessions.length} phiên ôn',
          time: finishedSessions.isEmpty
              ? studySessions.first.startAt
              : finishedSessions.last.endAt,
          message: finishedSessions.length == studySessions.length
              ? 'Xong hết phiên ôn hôm nay, nghỉ ngơi xứng đáng!'
              : 'Thêm một bước gần hơn tới mục tiêu!',
        ),
    ]..sort(_byCategoryThenTime);
    return NotificationsData(
      notifications: notifications,
      chronotype: chronotype,
    );
  }

  static int _byCategoryThenTime(AppNotification a, AppNotification b) {
    final byCategory = a.category.index.compareTo(b.category.index);
    return byCategory != 0 ? byCategory : a.time.compareTo(b.time);
  }

  static String remainingLabel(Duration remaining) {
    if (remaining.inDays >= 1) return '${remaining.inDays} ngày';
    if (remaining.inHours >= 1) return '${remaining.inHours} giờ';
    return '${remaining.inMinutes.clamp(1, 59)} phút';
  }

  static Future<T?> _orNull<T>(Future<T> future) async {
    try {
      return await future;
    } on Exception {
      return null;
    }
  }
}
