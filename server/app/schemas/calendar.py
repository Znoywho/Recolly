from datetime import datetime
from uuid import UUID

from pydantic import BaseModel, Field

from app.models.enums import ConflictPolicy, SyncMode
from app.schemas.common import ORMModel, PatchModel
from app.schemas.event import EventRead, EventSaved


class CalendarStatus(ORMModel):
    connected: bool
    google_email: str | None
    calendar_id: str | None
    sync_mode: SyncMode = Field(description="off = paused, push = app → Google (the only direction).")
    conflict_policy: ConflictPolicy = Field(description="Deprecated: no effect since two-way sync was removed.")
    two_way_sync: bool = Field(description="Deprecated: always false.")
    last_synced_at: datetime | None
    pending_count: int
    conflict_count: int = Field(description="Deprecated: always 0.")


class CalendarSettingsUpdate(PatchModel):
    non_nullable = frozenset({"calendar_id", "sync_mode", "conflict_policy"})

    calendar_id: str | None = Field(default=None, min_length=1, max_length=1024,
                                    description="`primary` or a calendar ID the user can write to.")
    sync_mode: SyncMode | None = None
    conflict_policy: ConflictPolicy | None = Field(default=None, description="Deprecated: stored, no effect.")


class SyncRequest(BaseModel):
    event_ids: list[UUID] | None = Field(default=None, description="Only these events, also `not_synced` ones "
                                         "made before connecting; null = all pending.")


class SyncResult(BaseModel):
    pushed: int
    failed: int
    pulled: int = Field(default=0, description="Deprecated: always 0.")
    conflicts: int = Field(default=0, description="Deprecated: always 0.")


class SyncCheck(BaseModel):
    """G9 answer: what can be pushed, before the user picks."""

    events: list[EventSaved] = Field(description="Events not on Google yet (next 28 days), each with the Google busy "
                                     "times it overlaps in `clashes`; `rescheduled` is always empty here.")
    rescheduled: list[EventRead] = Field(description="CP-SAT blocks re-planned out of Google busy times "
                                         "(also listed in `events`).")
