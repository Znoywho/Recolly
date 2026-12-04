"""Google Calendar sync (R30, R31, R45).

PostgreSQL is the source of truth and sync is one-way: app → Google. While a user is connected,
every new or edited event is `pending` and pushed right after commit (calendar_autopush). What
existed before connecting stays `not_synced` until the user picks it (G9 check, then G2 with ids).
Google is only read for busy times. Events are inserted with id = local UUID hex, so a retried push
never creates a duplicate.
"""

import logging
import uuid
from dataclasses import dataclass
from datetime import UTC, datetime, timedelta
from typing import Any
from zoneinfo import ZoneInfo

from sqlalchemy import delete, func, or_, select, update
from sqlalchemy.orm import Session

from app.core.errors import ApiError, validation_error
from app.core.security import decrypt, encrypt
from app.core.timeutil import now_utc
from app.models.calendar import CalendarConnection, CalendarDeletion
from app.models.enums import ConflictPolicy, EventKind, EventSource, SyncMode, SyncStatus
from app.models.event import Event, EventException
from app.models.user import User
from app.repository.event_repository import EventRepository
from app.service.schedule_guard import Busy, Clash, find_clashes, is_movable, move_blocks
from app.service.google import (
    APP_CALENDAR_SCOPE,
    GoogleAuthRevoked,
    GoogleClient,
    GoogleError,
    GoogleGrant,
    GoogleUnavailable,
)

logger = logging.getLogger(__name__)

TO_PUSH = (SyncStatus.PENDING, SyncStatus.ERROR)
UNPUSHED = (*TO_PUSH, SyncStatus.NOT_SYNCED)  # what G9 lists for the user to pick
CHECK_DAYS = 28  # G9 looks this far ahead, like the app's push page
UNTITLED = "(Không có tiêu đề)"
APP_CALENDAR_NAME = "Recolly"
# Fields compared to spot an edit made while a push was in flight.
MERGE_FIELDS = ("title", "description", "location", "start_at", "end_at", "all_day", "rrule")
PUSH_QUEUE_KEY = "gcal_push_users"  # Session.info key read by calendar_autopush after commit
# Google Calendar colorId per kind, so classes and study blocks are easy to tell apart.
COLOR_IDS = {EventKind.CLASS: "9", EventKind.STUDY: "10", EventKind.REST: "2", EventKind.BEDTIME: "8"}


@dataclass
class SyncResult:
    pushed: int = 0
    failed: int = 0


def api_error(exc: GoogleError) -> ApiError:
    if isinstance(exc, GoogleAuthRevoked) or exc.status == 403:
        return ApiError(403, "GOOGLE_SCOPE_MISSING",
                        "Google Calendar access was revoked or expired; connect again")
    if "not configured" in exc.reason:
        return ApiError(503, "GOOGLE_UNAVAILABLE", exc.reason)
    return ApiError(503, "GOOGLE_UNAVAILABLE", "Google Calendar is not reachable right now")


def require_connection(user: User) -> CalendarConnection:
    if user.calendar_connection is None:
        raise ApiError(409, "CALENDAR_NOT_CONNECTED", "Google Calendar is not connected")
    return user.calendar_connection


def _access_token(conn: CalendarConnection, google: GoogleClient) -> str:
    try:
        refresh_token = decrypt(conn.refresh_token_encrypted)
    except ApiError:
        raise
    except Exception:  # key rotated or data corrupted: same as a revoked grant
        raise GoogleAuthRevoked(401, "stored refresh token cannot be decrypted") from None
    return google.access_token(refresh_token)


# ─────────────────────────── Connection ───────────────────────────

def queue_push(db: Session, user_id: uuid.UUID) -> None:
    """Ask for an automatic push of this user's pending changes once the transaction commits."""
    db.info.setdefault(PUSH_QUEUE_KEY, set()).add(user_id)


def _target_calendar(user: User, grant: GoogleGrant, google: GoogleClient | None) -> str:
    """Recolly's own calendar when the grant allows creating it, else the primary calendar."""
    if google is None or APP_CALENDAR_SCOPE not in grant.scopes or grant.refresh_token is None:
        return "primary"
    try:
        return google.create_calendar(google.access_token(grant.refresh_token), APP_CALENDAR_NAME, user.timezone)
    except GoogleError as exc:
        logger.warning("Could not create the Recolly calendar, using primary: %s", exc)
        return "primary"


def save_connection(db: Session, user: User, grant: GoogleGrant,
                    google: GoogleClient | None = None) -> CalendarConnection | None:
    """Create or refresh the Calendar link after A1/G6 granted the calendar scope.

    A new link writes to a "Recolly" calendar when the app-calendar scope was granted.
    Returns None when Google sent no refresh token and nothing is stored yet.
    """
    conn = user.calendar_connection
    if grant.refresh_token is None:
        return conn
    encrypted = encrypt(grant.refresh_token)
    if conn is not None:
        conn.google_email = grant.email or conn.google_email
        conn.refresh_token_encrypted = encrypted
        return conn
    conn = CalendarConnection(user_id=user.id, google_email=grant.email or user.email,
                              calendar_id=_target_calendar(user, grant, google),
                              sync_mode=SyncMode.PUSH, conflict_policy=ConflictPolicy.ASK,
                              refresh_token_encrypted=encrypted)
    user.calendar_connection = conn
    db.flush()
    # Events made before connecting stay `not_synced`: the app asks which ones to push (G9 → G2).
    return conn


def _delete_app_calendar(conn: CalendarConnection, google: GoogleClient, refresh_token: str) -> None:
    """Delete the "Recolly" calendar on disconnect (best effort).

    The app only holds calendar.events + calendar.app.created, so Google refuses (403) to delete
    any calendar the app did not create, e.g. one the user picked in G8.
    """
    try:
        google.delete_calendar(google.access_token(refresh_token), conn.calendar_id)
    except GoogleError as exc:
        logger.info("Calendar %s kept on disconnect: %s", conn.calendar_id, exc)


def disconnect(db: Session, user: User, google: GoogleClient) -> None:
    """G7: revoke Google access, keep local events as `not_synced`."""
    conn = user.calendar_connection
    if conn is None:
        return
    try:
        refresh_token = decrypt(conn.refresh_token_encrypted)
    except Exception:
        refresh_token = None
    if refresh_token:
        if conn.calendar_id != "primary":
            _delete_app_calendar(conn, google, refresh_token)
        google.revoke(refresh_token)
    db.execute(delete(CalendarDeletion).where(CalendarDeletion.user_id == user.id))
    db.execute(update(Event).where(Event.user_id == user.id)
               .values(sync_status=SyncStatus.NOT_SYNCED))
    db.delete(conn)
    user.calendar_connection = None
    db.flush()


def status(db: Session, user: User) -> dict[str, Any]:
    conn = user.calendar_connection
    if conn is None:
        return {"connected": False, "google_email": None, "calendar_id": None, "sync_mode": SyncMode.OFF,
                "conflict_policy": ConflictPolicy.ASK, "two_way_sync": False, "last_synced_at": None,
                "pending_count": 0, "conflict_count": 0}
    # Also events made before connecting that are still ahead: they wait for the user to pick them (G9)
    waiting = (Event.sync_status == SyncStatus.NOT_SYNCED) & or_(Event.end_at > now_utc(), Event.rrule.is_not(None))
    pending = db.scalar(select(func.count()).select_from(Event).where(
        Event.user_id == user.id, or_(Event.sync_status.in_(TO_PUSH), waiting)))
    deletions = db.scalar(select(func.count()).select_from(CalendarDeletion).where(
        CalendarDeletion.user_id == user.id))
    return {"connected": True, "google_email": conn.google_email, "calendar_id": conn.calendar_id,
            "sync_mode": conn.sync_mode, "conflict_policy": conn.conflict_policy,
            "two_way_sync": False, "last_synced_at": conn.last_synced_at,
            "pending_count": pending + deletions, "conflict_count": 0}


def update_settings(db: Session, user: User, google: GoogleClient, *, calendar_id: str | None = None,
                    sync_mode: SyncMode | None = None, conflict_policy: ConflictPolicy | None = None) -> None:
    """G8. Moving to another calendar re-pushes everything there; old copies are left alone.
    Leaving `off` pushes what changed while paused."""
    conn = require_connection(user)
    try:
        if calendar_id is not None and calendar_id != conn.calendar_id:
            token = _access_token(conn, google)
            if not google.can_write(token, calendar_id):
                raise validation_error("calendar_id", "Calendar not found or not writable")
            conn.calendar_id = calendar_id
            # Copies pulled from the old calendar belong there, and so do occurrences changed on it.
            series = select(Event.id).where(Event.user_id == user.id)
            db.execute(delete(Event).where(Event.id.in_(select(EventException.moved_event_id)
                                                        .where(EventException.event_id.in_(series)))))
            db.execute(delete(EventException).where(EventException.event_id.in_(series)))
            db.execute(delete(Event).where(Event.user_id == user.id,
                                           Event.source == EventSource.GOOGLE))
            db.execute(update(Event).where(Event.user_id == user.id).values(
                google_event_id=None, google_etag=None, synced_snapshot=None, sync_status=SyncStatus.PENDING))
            queue_push(db, user.id)
        if conflict_policy is not None:
            conn.conflict_policy = conflict_policy
        if sync_mode is not None:
            if conn.sync_mode is SyncMode.OFF and sync_mode is not SyncMode.OFF:
                queue_push(db, user.id)
            conn.sync_mode = sync_mode
    except GoogleError as exc:
        raise api_error(exc) from exc
    db.flush()


# ─────────────────────────── Mapping ───────────────────────────

def to_google(event: Event, tz: ZoneInfo) -> dict[str, Any]:
    body: dict[str, Any] = {
        "summary": event.title,
        "description": event.description,
        "location": event.location,
        "extendedProperties": {"private": {"recolly_id": str(event.id)}},
    }
    if event.moved_from is None:  # one occurrence of a series cannot carry a recurrence
        body["recurrence"] = [f"RRULE:{event.rrule}", *_exdates(event, tz)] if event.rrule else []
    if event.kind in COLOR_IDS:
        body["colorId"] = COLOR_IDS[event.kind]
    if event.all_day:
        start = event.start_at.astimezone(tz).date()
        end = max(event.end_at.astimezone(tz).date(), start + timedelta(days=1))
        body["start"] = {"date": start.isoformat()}
        body["end"] = {"date": end.isoformat()}
    else:
        body["start"] = {"dateTime": event.start_at.astimezone(tz).isoformat(), "timeZone": tz.key}
        body["end"] = {"dateTime": event.end_at.astimezone(tz).isoformat(), "timeZone": tz.key}
    return body


def _exdates(event: Event, tz: ZoneInfo) -> list[str]:
    """EXDATE lines for occurrences edited or deleted on their own, so Google skips them too."""
    if event.all_day:
        return [f"EXDATE;VALUE=DATE:{e.original_start.astimezone(tz):%Y%m%d}" for e in event.exceptions]
    return [f"EXDATE;TZID={tz.key}:{e.original_start.astimezone(tz):%Y%m%dT%H%M%S}" for e in event.exceptions]


def _utc_iso(value: datetime | str) -> str:
    """One spelling per instant, so a base and a new version compare equal when unchanged."""
    moment = datetime.fromisoformat(value) if isinstance(value, str) else value
    return moment.astimezone(UTC).isoformat()


def event_fields(event: Event) -> dict[str, Any]:
    """The merge fields of a local event, in snapshot form."""
    return {"title": event.title, "description": event.description, "location": event.location,
            "start_at": _utc_iso(event.start_at), "end_at": _utc_iso(event.end_at),
            "all_day": event.all_day, "rrule": event.rrule}


def _committed_fields(db: Session, event: Event) -> dict[str, Any] | None:
    """The merge fields of `event` as committed now (None once deleted), to spot an edit made while
    Google was answering. Locks the row until this sync commits, so a later edit waits and then sets
    `pending` again."""
    columns = [getattr(Event, field) for field in MERGE_FIELDS]
    row = db.execute(select(*columns).where(Event.id == event.id).with_for_update()).one_or_none()
    if row is None:
        return None
    current = dict(zip(MERGE_FIELDS, row))
    current["start_at"], current["end_at"] = _utc_iso(current["start_at"]), _utc_iso(current["end_at"])
    return current


def _mark_synced(event: Event, saved: dict[str, Any]) -> None:
    event.google_event_id = saved["id"]
    event.google_etag = saved.get("etag")
    event.sync_status = SyncStatus.SYNCED
    event.last_synced_at = now_utc()
    event.synced_snapshot = event_fields(event)


# ─────────────────────────── Push ───────────────────────────

def _insert(google: GoogleClient, token: str, calendar_id: str, event: Event,
            body: dict[str, Any], *, reuse_id: bool) -> dict[str, Any]:
    if not reuse_id:
        return google.insert_event(token, calendar_id, body)
    try:
        return google.insert_event(token, calendar_id, {**body, "id": event.id.hex})
    except GoogleError as exc:
        if exc.status != 409:
            raise
    # 409: an earlier push got through but its answer was lost.
    existing = google.get_event(token, calendar_id, event.id.hex)
    if existing is None or existing.get("status") == "cancelled":
        return google.insert_event(token, calendar_id, body)
    return google.patch_event(token, calendar_id, event.id.hex, body)


def _push_event(db: Session, google: GoogleClient, token: str, conn: CalendarConnection,
                event: Event, tz: ZoneInfo, result: SyncResult) -> None:
    """Insert or patch one event (app wins: no If-Match, Google edits are not merged)."""
    body = to_google(event, tz)
    try:
        if event.google_event_id is None:
            saved = _insert(google, token, conn.calendar_id, event, body, reuse_id=True)
        else:
            try:
                saved = google.patch_event(token, conn.calendar_id, event.google_event_id, body)
            except GoogleError as exc:
                if exc.status not in (404, 410):
                    raise
                saved = _insert(google, token, conn.calendar_id, event, body, reuse_id=False)
    except (GoogleAuthRevoked, GoogleUnavailable):
        raise
    except GoogleError as exc:
        logger.warning("Push of event %s failed: %s", event.id, exc)
        event.sync_status = SyncStatus.ERROR
        result.failed += 1
        return
    current = _committed_fields(db, event)
    if current is None:
        # Deleted meanwhile, maybe before it had a Google id to queue a deletion with: remove the copy now.
        try:
            google.delete_event(token, conn.calendar_id, saved["id"])
        except (GoogleAuthRevoked, GoogleUnavailable):
            raise
        except GoogleError as exc:
            logger.warning("Delete of Google event %s failed: %s", saved["id"], exc)
        return
    # Occurrences skipped (edited or deleted alone) meanwhile change the EXDATEs, not the fields
    pushed_skips = {e.original_start for e in event.exceptions}
    committed_skips = set(db.scalars(select(EventException.original_start)
                                     .where(EventException.event_id == event.id)))
    if current != event_fields(event) or committed_skips != pushed_skips:
        # Google has the version this sync read (still in `event`): make it the base and keep the
        # newer edit pending, so the next push sends it without a false conflict.
        event.google_event_id, event.google_etag = saved["id"], saved.get("etag")
        event.synced_snapshot = event_fields(event)
    else:
        _mark_synced(event, saved)
    result.pushed += 1


def _push(db: Session, user: User, conn: CalendarConnection, google: GoogleClient, token: str,
          tz: ZoneInfo, result: SyncResult, event_ids: list[uuid.UUID] | None) -> None:
    for row in db.scalars(select(CalendarDeletion).where(CalendarDeletion.user_id == user.id)).all():
        try:
            google.delete_event(token, row.calendar_id, row.google_event_id)
        except (GoogleAuthRevoked, GoogleUnavailable):
            raise
        except GoogleError as exc:
            logger.warning("Delete of Google event %s failed: %s", row.google_event_id, exc)
            result.failed += 1
            continue
        db.delete(row)
        result.pushed += 1

    statement = select(Event).where(Event.user_id == user.id, Event.sync_status.in_(TO_PUSH))
    if event_ids is not None:
        # Picked by the user, so events made before connecting (`not_synced`) go up too.
        statement = select(Event).where(Event.user_id == user.id, Event.sync_status.in_(UNPUSHED),
                                        Event.id.in_(event_ids))
    for event in db.scalars(statement.order_by(Event.start_at)).all():
        _push_event(db, google, token, conn, event, tz, result)


# ─────────────────────────── Sync ───────────────────────────

def _lock(db: Session, conn: CalendarConnection) -> None:
    """One sync per user at a time (a manual sync and an automatic push may overlap)."""
    db.execute(select(CalendarConnection.id).where(CalendarConnection.id == conn.id).with_for_update())


def sync(db: Session, user: User, google: GoogleClient,
         event_ids: list[uuid.UUID] | None = None) -> SyncResult:
    """G2 and the automatic push after a change: push deletions and pending events
    (only `event_ids` when given, including events picked from before connecting)."""
    conn = require_connection(user)
    if conn.sync_mode is SyncMode.OFF:
        raise ApiError(409, "CALENDAR_SYNC_OFF", "Google Calendar sync is turned off in settings")
    _lock(db, conn)
    tz = ZoneInfo(user.timezone)
    result = SyncResult()
    try:
        token = _access_token(conn, google)
        _push(db, user, conn, google, token, tz, result, event_ids)
    except GoogleError as exc:
        # Keep what already reached Google, so the next push patches instead of inserting again.
        db.commit()
        raise api_error(exc) from exc
    conn.last_synced_at = now_utc()
    db.flush()
    logger.info("GCal sync user=%s %s", user.id, result)
    return result


# ─────────────────────────── Busy times ───────────────────────────

def google_busy(user: User, google: GoogleClient, start: datetime, end: datetime) -> list[Busy]:
    """Busy times on the primary Google calendar in [start, end); [] when sync is off or Google fails.

    Skips Recolly's own events and events marked "free" on Google.
    """
    conn = user.calendar_connection
    if conn is None or conn.sync_mode is SyncMode.OFF:
        return []
    try:
        items = google.busy_events(_access_token(conn, google), "primary", start, end)
    except GoogleError as exc:
        logger.warning("Busy times of user %s unavailable: %s", user.id, exc)
        return []
    return [Busy(datetime.fromisoformat(item["start"]["dateTime"]), datetime.fromisoformat(item["end"]["dateTime"]),
                 item.get("summary") or UNTITLED)
            for item in items
            if not ((item.get("extendedProperties") or {}).get("private") or {}).get("recolly_id")]


# ─────────────────────────── Check before a push ───────────────────────────

def _unpushed(db: Session, user: User, start: datetime, end: datetime) -> list[Event]:
    """Events with a time in [start, end) that are not on Google yet, earliest first."""
    return [event for event in EventRepository(db).list_candidates(user.id, start, end)
            if event.sync_status in UNPUSHED]


def check_before_push(db: Session, user: User, google: GoogleClient) -> tuple[list[tuple[Event, list[Clash]]],
                                                                               list[Event]]:
    """G9: what the user can push in the next CHECK_DAYS days, each with the Google busy times it overlaps.

    Easy clash, solved here: a CP-SAT block inside a Google busy time is re-planned (the new blocks wait
    as `not_synced` like the rest). Hard clash (class, manual event): only listed; the user decides.
    Returns ([(event, google clashes)], new blocks).
    """
    conn = require_connection(user)
    if conn.sync_mode is SyncMode.OFF:
        raise ApiError(409, "CALENDAR_SYNC_OFF", "Google Calendar sync is turned off in settings")
    start = now_utc()
    end = start + timedelta(days=CHECK_DAYS)
    busy = google_busy(user, google, start, end)
    in_busy = [Clash(e.title, e.start_at, e.end_at, e.id, e.kind, "recolly", True)
               for e in _unpushed(db, user, start, end)
               if is_movable(e) and any(b.start < e.end_at and e.start_at < b.end for b in busy)]
    _, moved = move_blocks(db, user, in_busy, busy)
    for block in moved:
        block.sync_status = SyncStatus.NOT_SYNCED
    db.flush()
    checked = [(event, [c for c in find_clashes(db, user, event, busy) if c.source == "google"])
               for event in _unpushed(db, user, start, end)]
    return checked, moved
