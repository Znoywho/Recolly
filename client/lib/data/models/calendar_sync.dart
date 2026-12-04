import 'enums.dart';
import 'event.dart';
import 'json_utils.dart';

/// G1 `GET /calendar/status`.
class CalendarStatus {
  const CalendarStatus({
    required this.connected,
    this.googleEmail,
    this.calendarId,
    required this.syncMode,
    required this.twoWaySync,
    this.lastSyncedAt,
    required this.pendingCount,
    required this.conflictCount,
  });

  factory CalendarStatus.fromJson(Json json) => CalendarStatus(
    connected: json['connected'] as bool,
    googleEmail: json['google_email'] as String?,
    calendarId: json['calendar_id'] as String?,
    syncMode: SyncMode.fromJson(json['sync_mode']),
    twoWaySync: json['two_way_sync'] as bool,
    lastSyncedAt: parseDateTimeOrNull(json['last_synced_at']),
    pendingCount: json['pending_count'] as int,
    conflictCount: json['conflict_count'] as int,
  );

  final bool connected;
  final String? googleEmail;

  /// `primary` or a calendar the user can write to.
  final String? calendarId;
  final SyncMode syncMode;

  /// Deprecated by the server: same as `syncMode == SyncMode.twoWay`.
  final bool twoWaySync;
  final DateTime? lastSyncedAt;
  final int pendingCount;
  final int conflictCount;

  Json toJson() => {
    'connected': connected,
    'google_email': googleEmail,
    'calendar_id': calendarId,
    'sync_mode': syncMode.toJson(),
    'two_way_sync': twoWaySync,
    'last_synced_at': formatDateTimeOrNull(lastSyncedAt),
    'pending_count': pendingCount,
    'conflict_count': conflictCount,
  };
}

/// G2 `POST /calendar/sync` response (also inside S2's result).
class SyncResult {
  const SyncResult({
    required this.pushed,
    required this.pulled,
    required this.failed,
    required this.conflicts,
  });

  factory SyncResult.fromJson(Json json) => SyncResult(
    pushed: json['pushed'] as int,
    pulled: json['pulled'] as int,
    failed: json['failed'] as int,
    conflicts: json['conflicts'] as int,
  );

  final int pushed;

  /// Changes imported from Google (two-way sync only).
  final int pulled;
  final int failed;
  final int conflicts;

  Json toJson() => {
    'pushed': pushed,
    'pulled': pulled,
    'failed': failed,
    'conflicts': conflicts,
  };
}

/// G9 `POST /calendar/sync/check`: what can be pushed, before the user picks.
class SyncCheck {
  const SyncCheck({required this.events, required this.rescheduled});

  factory SyncCheck.fromJson(Json json) => SyncCheck(
    events: [
      for (final e in json['events'] as List) CalendarEvent.fromJson(e as Json),
    ],
    rescheduled: [
      for (final e in json['rescheduled'] as List)
        CalendarEvent.fromJson(e as Json),
    ],
  );

  /// Not on Google yet (next 28 days); each carries its Google `clashes`.
  final List<CalendarEvent> events;

  /// Study blocks the server already moved out of Google busy times.
  final List<CalendarEvent> rescheduled;
}
