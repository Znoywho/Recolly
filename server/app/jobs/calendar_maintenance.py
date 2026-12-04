"""Daily Google Calendar upkeep: retry pushes that are still pending or failed, for every user with sync on.

Run once, or keep running (the `calendar-maintenance` Compose service), once at start then every day:
    python -m app.jobs.calendar_maintenance [--loop]
"""

import logging
import sys
import time
from collections import Counter
from datetime import timedelta

from sqlalchemy import select

from app.core.errors import ApiError
from app.db.session import SessionLocal
from app.models.calendar import CalendarConnection
from app.models.enums import SyncMode
from app.models.user import User
from app.service import calendar_sync
from app.service.google import GoogleClient, GoogleError, get_google_client

logger = logging.getLogger(__name__)

RUN_EVERY = timedelta(days=1)


def run_calendar_maintenance(google: GoogleClient | None = None) -> Counter:
    """For each user with sync on, in its own transaction: retry pushes that are still pending or failed.
    One failure skips only that user."""
    google = google or get_google_client()
    with SessionLocal() as db:
        user_ids = db.scalars(select(CalendarConnection.user_id)
                              .where(CalendarConnection.sync_mode != SyncMode.OFF)).all()
    counts: Counter = Counter()
    for user_id in user_ids:
        with SessionLocal() as db:
            try:
                user = db.get(User, user_id)
                calendar_sync.sync(db, user, google)
                db.commit()
                counts["pushed"] += 1
            except (GoogleError, ApiError) as exc:
                db.rollback()
                counts["failed"] += 1
                logger.warning("Calendar maintenance for user %s failed: %s", user_id, exc)
    return counts


if __name__ == "__main__":
    logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(name)s: %(message)s")
    while True:
        logger.info("Calendar maintenance run: %s", dict(run_calendar_maintenance()))
        if "--loop" not in sys.argv:
            break
        time.sleep(RUN_EVERY.total_seconds())
