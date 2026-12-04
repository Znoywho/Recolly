import '../api/api_client.dart';
import '../models/models.dart';

/// Google Calendar connection and one-way sync (G1, G2, G6–G9).
abstract interface class CalendarSyncRepository {
  Future<CalendarStatus> getStatus();

  /// G6: connects (or re-grants) Calendar with a new `serverAuthCode`
  /// requested with the `calendar.events` scope.
  Future<CalendarStatus> connect(String serverAuthCode);

  /// G7: local events stay, their sync status becomes `not_synced`.
  Future<void> disconnect();

  /// G8: changes the target calendar or the sync mode (off / one-way).
  Future<CalendarStatus> updateSettings({
    String? calendarId,
    SyncMode? syncMode,
  });

  /// G2: pushes pending events ([eventIds] `null` → all pending; given ids
  /// also push events made before connecting). Throws `ApiException` 403
  /// `GOOGLE_SCOPE_MISSING`, 409 `CALENDAR_NOT_CONNECTED` or 409
  /// `CALENDAR_SYNC_OFF` (mode `off`).
  Future<SyncResult> sync({List<String>? eventIds});

  /// G9: events not on Google yet with their Google clashes; study blocks in
  /// a Google busy time come back already moved (`rescheduled`).
  Future<SyncCheck> check();
}

class ApiCalendarSyncRepository implements CalendarSyncRepository {
  ApiCalendarSyncRepository(this._client);

  final ApiClient _client;

  @override
  Future<CalendarStatus> getStatus() async =>
      CalendarStatus.fromJson(await _client.get('calendar/status') as Json);

  @override
  Future<CalendarStatus> connect(String serverAuthCode) async =>
      CalendarStatus.fromJson(
        await _client.post(
          'calendar/connection',
          body: {'server_auth_code': serverAuthCode},
        ) as Json,
      );

  @override
  Future<void> disconnect() => _client.delete('calendar/connection');

  @override
  Future<CalendarStatus> updateSettings({
    String? calendarId,
    SyncMode? syncMode,
  }) async => CalendarStatus.fromJson(
    await _client.patch(
      'calendar/settings',
      body: {'calendar_id': ?calendarId, 'sync_mode': ?syncMode?.toJson()},
    ) as Json,
  );

  @override
  Future<SyncResult> sync({List<String>? eventIds}) async =>
      SyncResult.fromJson(
        await _client.post('calendar/sync', body: {'event_ids': eventIds})
            as Json,
      );

  @override
  Future<SyncCheck> check() async =>
      SyncCheck.fromJson(await _client.post('calendar/sync/check') as Json);
}
