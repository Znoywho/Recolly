import logging
from dataclasses import asdict

from fastapi import APIRouter, Response

from app.api.event_api import event_read
from app.core.deps import CurrentUser, DbSession, response_context
from app.core.errors import ApiError
from app.models.user import User
from app.schemas.calendar import CalendarSettingsUpdate, CalendarStatus, SyncCheck, SyncRequest, SyncResult
from app.schemas.event import ClashRead, EventSaved
from app.schemas.user import GoogleSignInRequest
from app.service import calendar_sync
from app.service.google import CALENDAR_SCOPE, GoogleDep, GoogleError, GoogleUnavailable

logger = logging.getLogger(__name__)

router = APIRouter(prefix="/calendar", tags=["Google Calendar"])


def _status(db: DbSession, user: User) -> CalendarStatus:
    return CalendarStatus.model_validate(calendar_sync.status(db, user), context=response_context(user))


@router.get("/status", response_model=CalendarStatus)
def get_calendar_status(user: CurrentUser, db: DbSession):
    """G1 · Connection and last sync info."""
    return _status(db, user)


@router.post("/connection", response_model=CalendarStatus)
def connect_calendar(body: GoogleSignInRequest, user: CurrentUser, db: DbSession, google: GoogleDep):
    """G6 · Connect (or re-grant) Google Calendar with a new `server_auth_code`."""
    try:
        grant = google.exchange_code(body.server_auth_code, require_identity=False)
    except GoogleUnavailable as exc:
        raise calendar_sync.api_error(exc) from exc
    except GoogleError as exc:
        logger.warning("Calendar connect user=%s: Google code rejected (%s)", user.id, exc)
        raise ApiError(400, "GOOGLE_CODE_INVALID", "Google rejected the server_auth_code") from exc
    if CALENDAR_SCOPE not in grant.scopes:
        raise ApiError(403, "GOOGLE_SCOPE_MISSING", "Google Calendar scope not granted")
    if calendar_sync.save_connection(db, user, grant, google) is None:
        logger.warning("Calendar connect user=%s: Google sent no refresh token", user.id)
        raise ApiError(400, "GOOGLE_CODE_INVALID",
                       "Google sent no refresh token; request offline access (forceCodeForRefreshToken)")
    db.flush()
    return _status(db, user)


@router.delete("/connection", status_code=204)
def disconnect_calendar(user: CurrentUser, db: DbSession, google: GoogleDep):
    """G7 · Disconnect; local events stay with `sync_status = not_synced`."""
    calendar_sync.disconnect(db, user, google)
    return Response(status_code=204)


@router.patch("/settings", response_model=CalendarStatus)
def update_calendar_settings(body: CalendarSettingsUpdate, user: CurrentUser, db: DbSession,
                             google: GoogleDep):
    """G8 · Change the target calendar or the sync mode (off / push)."""
    changes = body.changes()
    calendar_sync.update_settings(db, user, google, calendar_id=changes.get("calendar_id"),
                                  sync_mode=changes.get("sync_mode"), conflict_policy=changes.get("conflict_policy"))
    return _status(db, user)


@router.post("/sync", response_model=SyncResult)
def sync_calendar(user: CurrentUser, db: DbSession, google: GoogleDep, body: SyncRequest | None = None):
    """G2 · Push pending events and deletions, or only `event_ids` (picked after G9)."""
    result = calendar_sync.sync(db, user, google, body.event_ids if body else None)
    return SyncResult(**asdict(result))


@router.post("/sync/check", response_model=SyncCheck)
def check_calendar_sync(user: CurrentUser, db: DbSession, google: GoogleDep):
    """G9 · Before a push: CP-SAT blocks in a Google busy time are re-planned; every event not on Google
    yet (next 28 days) comes back with the Google busy times it still overlaps, for the user to pick."""
    checked, moved = calendar_sync.check_before_push(db, user, google)
    ctx = response_context(user)
    events = [EventSaved.model_validate(event, context=ctx).model_copy(update={
                  "clashes": [ClashRead.model_validate(c, from_attributes=True, context=ctx) for c in clashes]})
              for event, clashes in checked]
    return SyncCheck(events=events, rescheduled=[event_read(m, ctx) for m in moved])
