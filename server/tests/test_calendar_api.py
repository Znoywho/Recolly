import uuid
from datetime import datetime, timedelta
from zoneinfo import ZoneInfo

from app.service import calendar_sync
from tests.test_event_api import create as create_event
from tests.test_timetable_api import SUBJECT

API = "/api/v1"
TZ = ZoneInfo("Asia/Ho_Chi_Minh")
NOVEMBER = {"from": "2026-11-01T00:00:00+07:00", "to": "2026-11-30T00:00:00+07:00"}


def sync(client, headers):
    response = client.post(f"{API}/calendar/sync", headers=headers)
    assert response.status_code == 200, response.text
    return response.json()


def get_event(client, headers, event):
    return client.get(f"{API}/events/{event['id']}", headers=headers).json()


def test_status_when_not_connected(client, auth):
    assert client.get(f"{API}/calendar/status", headers=auth).json() == {
        "connected": False, "google_email": None, "calendar_id": None, "sync_mode": "off",
        "conflict_policy": "ask", "two_way_sync": False,
        "last_synced_at": None, "pending_count": 0, "conflict_count": 0}
    response = client.post(f"{API}/calendar/sync", headers=auth)
    assert response.status_code == 409
    assert response.json()["code"] == "CALENDAR_NOT_CONNECTED"


def connect(client, headers, google):
    google.add_grant("code", sub="sub", email="sv@gmail.com", calendar=True)
    response = client.post(f"{API}/calendar/connection", json={"server_auth_code": "code"}, headers=headers)
    assert response.status_code == 200, response.text
    return response.json()


def test_connecting_leaves_existing_events_for_the_user_to_pick(client, auth, google):
    event = create_event(client, auth)  # November: already past
    tomorrow = datetime.now(TZ) + timedelta(days=1)
    create_event(client, auth, start_at=tomorrow.isoformat(), end_at=(tomorrow + timedelta(hours=1)).isoformat())
    status = connect(client, auth, google)
    assert (status["connected"], status["pending_count"]) == (True, 1)  # only the one still ahead waits
    assert sync(client, auth)["pushed"] == 0  # nothing goes up without asking
    assert get_event(client, auth, event)["sync_status"] == "not_synced"

    picked = client.post(f"{API}/calendar/sync", json={"event_ids": [event["id"]]}, headers=auth).json()
    assert picked["pushed"] == 1
    assert get_event(client, auth, event)["sync_status"] == "synced"
    assert [e["summary"] for e in google.events()] == ["Họp nhóm"]


def test_reconnect_with_calendar_only_code(client, auth, user, google):
    """The sync screen asks only for the calendar scope: no id_token, so no sub or email."""
    google.add_grant("code", sub=None, email="", calendar=True)
    response = client.post(f"{API}/calendar/connection", json={"server_auth_code": "code"}, headers=auth)
    assert response.status_code == 200, response.text
    assert response.json()["google_email"] == user.email


def test_connect_errors(client, auth, google):
    google.add_grant("no-scope", sub="sub", email="sv@gmail.com", calendar=False)
    google.add_grant("no-refresh", sub="sub", email="sv@gmail.com", calendar=True, refresh_token=None)
    cases = {"no-scope": (403, "GOOGLE_SCOPE_MISSING"), "no-refresh": (400, "GOOGLE_CODE_INVALID"),
             "unknown": (400, "GOOGLE_CODE_INVALID")}
    for code, (status, error) in cases.items():
        response = client.post(f"{API}/calendar/connection", json={"server_auth_code": code}, headers=auth)
        assert (response.status_code, response.json()["code"]) == (status, error)


def test_push_insert_update_delete(client, connected, google):
    event = create_event(client, connected)
    assert sync(client, connected) == {"pushed": 1, "pulled": 0, "failed": 0, "conflicts": 0}
    [item] = google.events()
    assert item["id"] == uuid.UUID(event["id"]).hex
    assert item["summary"] == "Họp nhóm"
    assert item["start"] == {"dateTime": "2026-11-02T19:00:00+07:00", "timeZone": "Asia/Ho_Chi_Minh"}
    synced = get_event(client, connected, event)
    assert synced["sync_status"] == "synced"
    assert synced["google_event_id"] == item["id"]
    assert sync(client, connected)["pushed"] == 0

    client.patch(f"{API}/events/{event['id']}", json={"title": "Họp lớp"}, headers=connected)
    assert sync(client, connected)["pushed"] == 1
    assert google.events()[0]["summary"] == "Họp lớp"

    client.delete(f"{API}/events/{event['id']}", headers=connected)
    assert client.get(f"{API}/calendar/status", headers=connected).json()["pending_count"] == 1
    assert sync(client, connected)["pushed"] == 1
    assert google.events() == []


def test_class_events_are_pushed_as_one_recurring_event(client, connected, google):
    client.post(f"{API}/timetable", json={"subjects": [SUBJECT]}, headers=connected)
    sync(client, connected)
    [item] = google.events()
    assert item["recurrence"] == ["RRULE:FREQ=WEEKLY;BYDAY=WE;UNTIL=20261220T165959Z"]
    assert item["colorId"] == "9"
    assert item["start"]["dateTime"] == "2026-09-09T07:30:00+07:00"


def test_retry_after_a_lost_answer_does_not_duplicate(client, connected, google):
    event = create_event(client, connected)
    # An earlier push reached Google but its answer was lost.
    google.insert_event("access-token", "primary", {"id": uuid.UUID(event["id"]).hex, "summary": "old"})
    assert sync(client, connected)["pushed"] == 1
    assert [e["summary"] for e in google.events()] == ["Họp nhóm"]


def test_disconnect_keeps_local_events(client, connected, google):
    event = create_event(client, connected)
    sync(client, connected)
    assert client.delete(f"{API}/calendar/connection", headers=connected).status_code == 204
    assert google.revoked_tokens == ["google-refresh-token"]
    assert client.get(f"{API}/calendar/status", headers=connected).json()["connected"] is False
    assert get_event(client, connected, event)["sync_status"] == "not_synced"


def test_revoked_access_and_google_outage(client, connected, google):
    create_event(client, connected)
    google.revoked = True
    response = client.post(f"{API}/calendar/sync", headers=connected)
    assert (response.status_code, response.json()["code"]) == (403, "GOOGLE_SCOPE_MISSING")
    google.revoked = False
    google.down = True
    response = client.post(f"{API}/calendar/sync", headers=connected)
    assert (response.status_code, response.json()["code"]) == (503, "GOOGLE_UNAVAILABLE")


def test_settings_move_to_another_calendar(client, connected, google):
    google.calendars["study"] = {}
    event = create_event(client, connected)
    sync(client, connected)
    response = client.patch(f"{API}/calendar/settings", json={"calendar_id": "study"}, headers=connected)
    assert response.json()["calendar_id"] == "study"
    assert get_event(client, connected, event)["sync_status"] == "pending"
    sync(client, connected)
    assert [e["summary"] for e in google.events("study")] == ["Họp nhóm"]

    unknown = client.patch(f"{API}/calendar/settings", json={"calendar_id": "nope"}, headers=connected)
    assert unknown.status_code == 422


def test_daily_job_skips_a_revoked_user_and_keeps_going(client, connected, google):
    from app.jobs.calendar_maintenance import run_calendar_maintenance

    google.revoked = True
    assert run_calendar_maintenance(google) == {"failed": 1}


def test_only_a_todo_with_a_fixed_slot_becomes_an_event(client, connected, google):
    def summaries():
        return sorted(e["summary"] for e in google.events())

    todo = client.post(f"{API}/todos", json={"title": "Nộp báo cáo", "category": "assignment",
                                             "deadline_at": "2026-11-20T23:59:00+07:00"}, headers=connected).json()
    assert todo["difficulty"] == 5  # default of its category
    create_event(client, connected, title="Nộp báo cáo", kind="study", todo_id=todo["id"])
    assert sync(client, connected)["pushed"] == 1
    assert summaries() == ["Nộp báo cáo"]  # the study block; a deadline alone is not an event

    url = f"{API}/todos/{todo['id']}"
    client.patch(url, json={"title": "Báo cáo cuối kỳ"}, headers=connected)
    assert sync(client, connected)["pushed"] == 1
    assert summaries() == ["Báo cáo cuối kỳ"]  # the study block follows the new title

    client.patch(url, json={"start_at": "2026-11-19T08:00:00+07:00", "end_at": "2026-11-19T10:00:00+07:00"},
                 headers=connected)
    assert sync(client, connected)["pushed"] == 1
    assert summaries() == ["Báo cáo cuối kỳ", "Báo cáo cuối kỳ"]
    slot = next(e for e in google.events() if e["start"]["dateTime"].startswith("2026-11-19T08:00"))
    assert slot["end"]["dateTime"] == "2026-11-19T10:00:00+07:00"

    client.patch(url, json={"status": "done"}, headers=connected)
    assert sync(client, connected)["pushed"] == 1
    assert summaries() == ["Báo cáo cuối kỳ"]

    client.patch(url, json={"status": "todo"}, headers=connected)
    client.delete(url, headers=connected)
    sync(client, connected)
    assert summaries() == ["Báo cáo cuối kỳ"]  # deleting the todo removes its own slot, not study blocks


def settings(client, headers, **body):
    response = client.patch(f"{API}/calendar/settings", json=body, headers=headers)
    assert response.status_code == 200, response.text
    return response.json()


def test_sync_modes(client, connected, google):
    status = client.get(f"{API}/calendar/status", headers=connected).json()
    assert (status["sync_mode"], status["calendar_id"]) == ("push", "primary")  # default: one-way

    event = create_event(client, connected)
    sync(client, connected)
    google.edit_on_google(uuid.UUID(event["id"]).hex, summary="Sửa trên Google")
    assert sync(client, connected)["pulled"] == 0  # one-way: Google edits stay on Google
    assert get_event(client, connected, event)["title"] == "Họp nhóm"

    assert settings(client, connected, sync_mode="off")["two_way_sync"] is False
    response = client.post(f"{API}/calendar/sync", headers=connected)
    assert (response.status_code, response.json()["code"]) == (409, "CALENDAR_SYNC_OFF")

    removed = client.patch(f"{API}/calendar/settings", json={"sync_mode": "two_way"}, headers=connected)
    assert removed.status_code == 422  # two-way sync was removed


def test_a_new_link_writes_to_its_own_recolly_calendar(client, auth, google):
    google.add_grant("code", sub="sub", email="sv@gmail.com", calendar=True, app_calendar=True)
    status = client.post(f"{API}/calendar/connection", json={"server_auth_code": "code"}, headers=auth).json()
    assert status["calendar_id"].startswith("recolly")
    create_event(client, auth)
    sync(client, auth)
    assert google.events() == [] and len(google.events(status["calendar_id"])) == 1


def test_changes_are_pushed_automatically_after_commit(client, connected, google, monkeypatch):
    from app.service import calendar_autopush

    monkeypatch.setattr(calendar_autopush, "ENABLED", True)
    monkeypatch.setattr(calendar_autopush, "run", lambda user_id: calendar_autopush.push_now(user_id, google))
    event = create_event(client, connected)
    assert [e["summary"] for e in google.events()] == ["Họp nhóm"]
    assert get_event(client, connected, event)["sync_status"] == "synced"

    settings(client, connected, sync_mode="off")
    client.patch(f"{API}/events/{event['id']}", json={"title": "Đổi khi tắt sync"}, headers=connected)
    assert google.events()[0]["summary"] == "Họp nhóm"  # paused
    settings(client, connected, sync_mode="push")  # turning it back on pushes what waited
    assert google.events()[0]["summary"] == "Đổi khi tắt sync"


def test_google_busy_times_are_reported_as_clashes(client, connected, google):
    google.add_on_google("Họp CLB", datetime(2026, 11, 2, 19, 30, tzinfo=TZ))
    event = create_event(client, connected)  # 19:00-20:00 the same evening
    [clash] = event["clashes"]
    assert (clash["title"], clash["source"], clash["event_id"], clash["movable"]) == ("Họp CLB", "google", None, False)


def test_disconnect_deletes_only_the_calendar_the_app_created(client, auth, google):
    google.add_grant("code", sub="sub", email="sv@gmail.com", calendar=True, app_calendar=True)
    calendar_id = client.post(f"{API}/calendar/connection", json={"server_auth_code": "code"},
                              headers=auth).json()["calendar_id"]
    assert client.delete(f"{API}/calendar/connection", headers=auth).status_code == 204
    assert calendar_id not in google.calendars and "primary" in google.calendars


def push_only_sync(client, headers, google):
    """Run the automatic push the way calendar_autopush does (its own session)."""
    from app.db.session import SessionLocal
    from app.models.user import User

    with SessionLocal() as db:
        user = db.get(User, uuid.UUID(client.get(f"{API}/users/me", headers=headers).json()["id"]))
        result = calendar_sync.sync(db, user, google)
        db.commit()
    return result


def test_an_edit_made_while_google_answers_is_pushed_next(client, connected, google, monkeypatch):
    event = create_event(client, connected)
    insert = google.insert_event

    def insert_while_the_user_edits(*args, **kwargs):
        saved = insert(*args, **kwargs)  # Google has v1; the answer is still on its way back
        client.patch(f"{API}/events/{event['id']}", json={"title": "Họp lớp"}, headers=connected)
        return saved

    monkeypatch.setattr(google, "insert_event", insert_while_the_user_edits)
    push_only_sync(client, connected, google)
    assert get_event(client, connected, event)["sync_status"] == "pending"

    monkeypatch.setattr(google, "insert_event", insert)
    assert sync(client, connected)["pushed"] == 1
    assert google.events()[0]["summary"] == "Họp lớp"


def test_an_edit_loaded_before_a_push_still_becomes_pending(client, connected, google):
    from app.db.session import SessionLocal
    from app.models.event import Event
    from app.models.user import User
    from app.service.event_service import mark_changed

    event = create_event(client, connected)
    with SessionLocal() as api_db:
        stale = api_db.get(Event, uuid.UUID(event["id"]))  # loaded while still pending
        assert sync(client, connected)["pushed"] == 1  # another transaction marks it synced
        stale.title = "Họp lớp"
        mark_changed(stale, api_db.get(User, stale.user_id))
        api_db.commit()
    assert get_event(client, connected, event)["sync_status"] == "pending"
    assert sync(client, connected)["pushed"] == 1
    assert google.events()[0]["summary"] == "Họp lớp"


def test_daily_job_retries_pushes_that_failed(client, connected, google):
    from app.jobs.calendar_maintenance import run_calendar_maintenance

    google.down = True
    event = create_event(client, connected)
    client.post(f"{API}/calendar/sync", headers=connected)  # Google is down: the event waits
    google.down = False
    assert run_calendar_maintenance(google) == {"pushed": 1}
    assert get_event(client, connected, event)["sync_status"] == "synced"
    assert [e["summary"] for e in google.events()] == ["Họp nhóm"]


def test_an_event_deleted_while_its_first_push_is_in_flight_leaves_nothing_on_google(client, connected, google,
                                                                                      monkeypatch):
    event = create_event(client, connected)
    insert = google.insert_event

    def insert_while_the_user_deletes(*args, **kwargs):
        saved = insert(*args, **kwargs)
        client.delete(f"{API}/events/{event['id']}", headers=connected)  # knows no Google copy yet
        return saved

    monkeypatch.setattr(google, "insert_event", insert_while_the_user_deletes)
    push_only_sync(client, connected, google)
    assert google.events() == []


def check(client, headers):
    response = client.post(f"{API}/calendar/sync/check", headers=headers)
    assert response.status_code == 200, response.text
    return response.json()


def test_check_lists_unpushed_events_with_their_google_clashes(client, auth, google):
    tomorrow = datetime.now(TZ).replace(hour=19, minute=0, second=0, microsecond=0) + timedelta(days=1)
    clashing = create_event(client, auth, title="Học nhóm", start_at=tomorrow.isoformat(),
                            end_at=(tomorrow + timedelta(hours=1)).isoformat())
    free = create_event(client, auth, title="Chạy bộ", start_at=(tomorrow + timedelta(days=1)).isoformat(),
                        end_at=(tomorrow + timedelta(days=1, hours=1)).isoformat())
    create_event(client, auth, title="Đã qua")  # November: outside the 28 days ahead
    connect(client, auth, google)
    google.add_on_google("Họp CLB", tomorrow + timedelta(minutes=30))
    google.add_on_google("Rảnh", tomorrow + timedelta(days=1), transparency="transparent")  # "free" on Google

    result = check(client, auth)
    assert result["rescheduled"] == []
    listed = {e["title"]: e for e in result["events"]}
    assert list(listed) == ["Học nhóm", "Chạy bộ"]
    [clash] = listed["Học nhóm"]["clashes"]
    assert (clash["title"], clash["source"], clash["movable"]) == ("Họp CLB", "google", False)
    assert listed["Chạy bộ"]["clashes"] == []
    assert {e["sync_status"] for e in result["events"]} == {"not_synced"}

    # The user keeps only the event without a clash.
    client.post(f"{API}/calendar/sync", json={"event_ids": [free["id"]]}, headers=auth)
    assert [e["title"] for e in check(client, auth)["events"]] == ["Học nhóm"]
    assert get_event(client, auth, clashing)["sync_status"] == "not_synced"


def test_check_needs_sync_on(client, connected):
    settings(client, connected, sync_mode="off")
    response = client.post(f"{API}/calendar/sync/check", headers=connected)
    assert (response.status_code, response.json()["code"]) == (409, "CALENDAR_SYNC_OFF")


def test_an_occurrence_edited_alone_is_excluded_from_the_series_on_google(client, connected, google):
    series = create_event(client, connected, title="Họp CLB", rrule="FREQ=WEEKLY;BYDAY=MO;UNTIL=20261130")
    sync(client, connected)
    items = client.get(f"{API}/events", params=NOVEMBER, headers=connected).json()["items"]
    client.patch(f"{API}/events/{series['id']}", headers=connected, json={
        "occurrence_start": items[1]["occurrence_start"],
        "start_at": "2026-11-10T20:00:00+07:00", "end_at": "2026-11-10T21:00:00+07:00"})
    sync(client, connected)
    on_google = google.events()
    [rule] = [e for e in on_google if e.get("recurrence")]
    assert "EXDATE;TZID=Asia/Ho_Chi_Minh:20261109T190000" in rule["recurrence"]
    [alone] = [e for e in on_google if not e.get("recurrence")]
    assert alone["start"]["dateTime"] == "2026-11-10T20:00:00+07:00"


def test_an_occurrence_deleted_while_the_series_is_pushed_still_reaches_google(client, connected, google,
                                                                               monkeypatch):
    series = create_event(client, connected, title="Họp CLB", rrule="FREQ=WEEKLY;BYDAY=MO;UNTIL=20261130")
    items = client.get(f"{API}/events", params=NOVEMBER, headers=connected).json()["items"]
    insert = google.insert_event

    def insert_while_the_user_deletes_one(*args, **kwargs):
        saved = insert(*args, **kwargs)  # Google has the series without any EXDATE
        client.delete(f"{API}/events/{series['id']}", headers=connected,
                      params={"occurrence_start": items[1]["occurrence_start"]})
        return saved

    monkeypatch.setattr(google, "insert_event", insert_while_the_user_deletes_one)
    push_only_sync(client, connected, google)
    assert get_event(client, connected, series)["sync_status"] == "pending"  # not marked synced

    monkeypatch.setattr(google, "insert_event", insert)
    sync(client, connected)
    [rule] = google.events()
    assert "EXDATE;TZID=Asia/Ho_Chi_Minh:20261109T190000" in rule["recurrence"]
