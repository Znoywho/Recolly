import uuid
from datetime import datetime, timedelta
from typing import Annotated
from zoneinfo import ZoneInfo

from fastapi import APIRouter, Query, Response
from pydantic import AwareDatetime
from sqlalchemy.orm import Session

from app.core.deps import CurrentUser, DbSession, response_context, user_tz
from app.core.errors import ApiError, not_found, validation_error
from app.core.timeutil import now_utc
from app.models.enums import EventKind, EventSource
from app.models.event import Event, EventException
from app.models.todo import Todo
from app.models.user import User
from app.repository.base_repository import BaseRepository
from app.repository.event_repository import EventRepository
from app.schemas.event import ClashRead, EventInput, EventList, EventRead, EventSaved, EventUpdate
from app.service import schedule_guard
from app.service.calendar_sync import google_busy
from app.service.google import GoogleClient, GoogleDep
from app.service.event_service import (
    Occurrence,
    forget_google_copy,
    initial_sync_status,
    mark_changed,
    normalize_rrule,
    occurrences,
    parse_rrule,
)

router = APIRouter(prefix="/events", tags=["Events"])

MAX_RANGE = timedelta(days=62)


def event_read(event: Event, ctx: dict, occurrence: Occurrence | None = None) -> EventRead:
    """Event response; a recurring instance carries its own times plus `occurrence_start`."""
    read = EventRead.model_validate(event, context=ctx)
    if occurrence is None or not occurrence.recurring:
        return read
    tz = ctx["tz"]
    return read.model_copy(update={"start_at": occurrence.start.astimezone(tz),
                                   "end_at": occurrence.end.astimezone(tz),
                                   "occurrence_start": occurrence.start.astimezone(tz)})


def guarded(db: Session, user: User, event: Event, google: GoogleClient) -> tuple[list[ClashRead], list[EventRead]]:
    """Check a just-saved event for clashes (app + Google busy times) and let CP-SAT blocks make room."""
    busy = google_busy(user, google, *schedule_guard.check_range(event, now_utc()))
    clashes, moved = schedule_guard.guard(db, user, event, busy)
    ctx = response_context(user)
    return ([ClashRead.model_validate(c, from_attributes=True, context=ctx) for c in clashes],
            [event_read(m, ctx) for m in moved])


def saved_read(db: Session, user: User, event: Event, google: GoogleClient) -> EventSaved:
    """E2/E4 answer: the event, its clashes and the blocks moved out of its way."""
    clashes, moved = guarded(db, user, event, google)
    read = EventSaved.model_validate(event, context=response_context(user))
    return read.model_copy(update={"clashes": clashes, "rescheduled": moved})


def checked_rrule(rule: str | None, start_at: datetime, tz: ZoneInfo) -> str | None:
    if rule is None:
        return None
    try:
        parse_rrule(rule, start_at, tz)
    except ValueError as exc:
        raise validation_error("rrule", f"Invalid RRULE: {exc}") from exc
    return normalize_rrule(rule, tz)


def check_todo(db: Session, user: User, todo_id: uuid.UUID | None) -> None:
    if todo_id is not None and BaseRepository(Todo, db).get_owned(todo_id, user.id) is None:
        raise not_found("todo")


@router.get("", response_model=EventList)
def list_events(
    user: CurrentUser,
    db: DbSession,
    from_: Annotated[AwareDatetime, Query(alias="from")],
    to: AwareDatetime,
    kind: EventKind | None = None,
    source: EventSource | None = None,
):
    """E1 · Events in [from, to); recurring series are expanded into instances."""
    if to <= from_:
        raise ApiError(400, "INVALID_RANGE", "`to` must be after `from`")
    if to - from_ > MAX_RANGE:
        raise ApiError(400, "RANGE_TOO_LARGE", "Range is longer than 62 days")
    events = EventRepository(db).list_candidates(user.id, from_, to, kind, source)
    ctx = response_context(user)
    return EventList(items=[event_read(o.event, ctx, o)
                            for o in occurrences(events, from_, to, user_tz(user))])


@router.post("", response_model=EventSaved, status_code=201)
def create_event(body: EventInput, user: CurrentUser, db: DbSession, google: GoogleDep):
    """E2 · Create an event (`source = manual`); CP-SAT blocks it overlaps are moved, other clashes listed."""
    check_todo(db, user, body.todo_id)
    event = EventRepository(db).create(Event(
        user_id=user.id,
        title=body.title,
        description=body.description,
        location=body.location,
        start_at=body.start_at,
        end_at=body.end_at,
        all_day=body.all_day,
        rrule=checked_rrule(body.rrule, body.start_at, user_tz(user)),
        kind=body.kind,
        source=EventSource.MANUAL,
        todo_id=body.todo_id,
        sync_status=initial_sync_status(user),
    ))
    return saved_read(db, user, event, google)


def _get_event(db: Session, user: User, event_id: uuid.UUID) -> Event:
    event = EventRepository(db).get_owned(event_id, user.id)
    if event is None:
        raise not_found("event")
    return event


@router.get("/{id}", response_model=EventRead)
def get_event(id: uuid.UUID, user: CurrentUser, db: DbSession):
    """E3 · Event detail (the series for a recurring event)."""
    return event_read(_get_event(db, user, id), response_context(user))


@router.patch("/{id}", response_model=EventSaved)
def update_event(id: uuid.UUID, body: EventUpdate, user: CurrentUser, db: DbSession, google: GoogleDep):
    """E4 · Edit an event (or the whole series); a synced event becomes `pending`; clashes as in E2."""
    event = _get_event(db, user, id)
    changes = body.changes()
    occurrence = changes.pop("occurrence_start", None)
    if occurrence is not None:
        return _edit_occurrence(db, user, event, occurrence, changes, google)
    if changes.get("kind") is EventKind.CLASS and event.subject_id is None:
        raise validation_error("kind", "kind `class` is reserved for timetable events")
    if "todo_id" in changes:
        check_todo(db, user, changes["todo_id"])
    start_at = changes.get("start_at", event.start_at)
    end_at = changes.get("end_at", event.end_at)
    if end_at <= start_at:
        raise ApiError(400, "INVALID_RANGE", "end_at must be after start_at")
    if "rrule" in changes or "start_at" in changes:  # a pulled rule stays untouched otherwise
        changes["rrule"] = checked_rrule(changes.get("rrule", event.rrule), start_at, user_tz(user))
    for field, value in changes.items():
        setattr(event, field, value)
    mark_changed(event, user)
    db.flush()
    return saved_read(db, user, event, google)


def _check_occurrence(user: User, event: Event, start: datetime) -> None:
    """`start` must be a not-yet-changed occurrence of the recurring `event`."""
    if not event.rrule:
        raise validation_error("occurrence_start", "Only a recurring event has occurrences")
    found = occurrences([event], start - timedelta(minutes=1), start + timedelta(minutes=1), user_tz(user))
    if not any(o.start == start for o in found):
        raise validation_error("occurrence_start", "Not an occurrence of this event (or already changed)")


# Fields one occurrence may change; rule, kind and todo stay the series'.
OCCURRENCE_FIELDS = {"title", "description", "location", "start_at", "end_at", "all_day"}


def _edit_occurrence(db: Session, user: User, event: Event, start: datetime, changes: dict,
                     google: GoogleClient) -> EventSaved:
    """E4 for one occurrence: the series skips it (EventException) and a copy with the changes
    takes its place; the series is pushed again so Google drops that date too (EXDATE)."""
    _check_occurrence(user, event, start)
    if extra := set(changes) - OCCURRENCE_FIELDS:
        raise validation_error(sorted(extra)[0], "Cannot be changed for one occurrence")
    moved = Event(user_id=user.id, title=event.title, description=event.description, location=event.location,
                  start_at=start, end_at=start + (event.end_at - event.start_at), all_day=event.all_day,
                  kind=event.kind, source=event.source, todo_id=event.todo_id,
                  sync_status=initial_sync_status(user))
    for field, value in changes.items():
        setattr(moved, field, value)
    if moved.end_at <= moved.start_at:
        raise ApiError(400, "INVALID_RANGE", "end_at must be after start_at")
    event.exceptions.append(EventException(original_start=start, moved_event=moved))
    mark_changed(event, user)
    db.add(moved)
    db.flush()
    return saved_read(db, user, moved, google)


@router.delete("/{id}", status_code=204)
def delete_event(id: uuid.UUID, user: CurrentUser, db: DbSession,
                 occurrence_start: Annotated[AwareDatetime | None, Query()] = None):
    """E5 · Delete an event (the whole series), or only `occurrence_start` of a recurring one;
    the Google copy follows on the next sync."""
    event = _get_event(db, user, id)
    if occurrence_start is not None:
        _check_occurrence(user, event, occurrence_start)
        event.exceptions.append(EventException(original_start=occurrence_start))
        mark_changed(event, user)
        db.flush()
        return Response(status_code=204)
    forget_google_copy(db, user, event)
    db.delete(event)
    db.flush()
    return Response(status_code=204)
