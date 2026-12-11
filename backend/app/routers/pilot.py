from __future__ import annotations

import json
from datetime import timedelta

from fastapi import APIRouter, Depends, Header, HTTPException
from fastapi.responses import HTMLResponse
from typing import Optional

from pydantic import BaseModel, Field
from sqlalchemy import func
from sqlalchemy.orm import Session

from app.config import get_settings
from app.db import get_db
from app.models_db import PilotEnrollment, PilotEvent, utcnow

router = APIRouter(prefix="/pilot", tags=["pilot"])


class PilotEnrollRequest(BaseModel):
    household_id: str = Field(max_length=64)
    cohort: str = Field(pattern="^(household|solo)$")


class PilotEventRequest(BaseModel):
    household_id: str
    event_type: str = Field(max_length=64)
    payload: dict = Field(default_factory=dict)


@router.post("/enroll")
async def enroll(body: PilotEnrollRequest, db: Session = Depends(get_db)):
    existing = db.query(PilotEnrollment).filter(PilotEnrollment.household_id == body.household_id).first()
    if existing:
        return {"status": "already_enrolled", "cohort": existing.cohort}
    row = PilotEnrollment(household_id=body.household_id, cohort=body.cohort)
    db.add(row)
    db.commit()
    return {"status": "enrolled", "cohort": body.cohort}


@router.post("/event")
async def log_event(body: PilotEventRequest, db: Session = Depends(get_db)):
    row = PilotEvent(
        household_id=body.household_id,
        event_type=body.event_type,
        payload_json=json.dumps(body.payload),
    )
    db.add(row)
    db.commit()
    return {"ok": True}


@router.get("/dashboard", response_class=HTMLResponse)
async def dashboard(
    db: Session = Depends(get_db),
    x_pilot_admin: Optional[str] = Header(default=None),
):
    settings = get_settings()
    if x_pilot_admin != settings.pilot_admin_token:
        raise HTTPException(status_code=401, detail="Pilot admin token required")

    enrollments = db.query(PilotEnrollment).count()
    week_ago = utcnow() - timedelta(days=28)
    active_4w = (
        db.query(PilotEvent.household_id)
        .filter(PilotEvent.created_at >= week_ago, PilotEvent.event_type == "active_day")
        .distinct()
        .count()
    )
    deposits = (
        db.query(func.count())
        .select_from(PilotEvent)
        .filter(PilotEvent.event_type == "willingness_deposit")
        .scalar()
    )
    confirm_events = db.query(PilotEvent).filter(PilotEvent.event_type == "confirm_batch").all()
    confirm_seconds = []
    for e in confirm_events:
        try:
            confirm_seconds.append(float(json.loads(e.payload_json).get("seconds", 0)))
        except (json.JSONDecodeError, TypeError):
            pass
    avg_confirm = sum(confirm_seconds) / len(confirm_seconds) if confirm_seconds else 0

    gate1 = (active_4w / enrollments * 100) if enrollments else 0
    gate2 = (deposits / enrollments * 100) if enrollments else 0
    gate3 = avg_confirm < 60

    html = f"""<!DOCTYPE html><html><head><meta charset="utf-8"/><title>Phase 0 Pilot</title>
    <style>body{{font-family:system-ui;max-width:720px;margin:2rem auto;padding:0 1rem}}
    .pass{{color:green}} .fail{{color:#b45309}}</style></head><body>
    <h1>§19 Phase 0 gates</h1>
    <ul>
    <li>Gate 1 week-4 active households: <strong>{gate1:.1f}%</strong> (target ≥40%)</li>
    <li>Gate 2 willingness deposit: <strong>{gate2:.1f}%</strong> (target ≥4% by week 4)</li>
    <li>Gate 3 parent confirm burden: <strong>{avg_confirm:.1f}s/day avg</strong> (target &lt;60s)</li>
    </ul>
    <p>Enrolled: {enrollments} · 4-week actives: {active_4w} · Deposits logged: {deposits}</p>
    <p>Log events from the app: <code>active_day</code>, <code>willingness_deposit</code>, <code>confirm_batch</code> with {{"seconds":N}}.</p>
    </body></html>"""
    return HTMLResponse(html)