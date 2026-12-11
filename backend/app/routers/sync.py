from __future__ import annotations

import json
from datetime import datetime, timezone

from typing import Any, Dict, List, Optional

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field
from sqlalchemy.orm import Session

from app.db import get_db
from app.models_db import HouseholdSync, User, utcnow
from app.services.auth import get_current_user
from app.services.badge_engine import evaluate_after_task

router = APIRouter(prefix="/sync", tags=["sync"])


class SyncPushRequest(BaseModel):
    household_id: str = Field(max_length=64)
    client_rev: int = 0
    household: dict
    street: Optional[Dict[str, Any]] = None


class SyncPushResponse(BaseModel):
    server_rev: int
    badges: List[Dict[str, Any]] = []


class SyncPullResponse(BaseModel):
    household: Optional[Dict[str, Any]]
    street: Optional[Dict[str, Any]]
    server_rev: int


@router.post("/push", response_model=SyncPushResponse)
async def push_sync(body: SyncPushRequest, user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    row = (
        db.query(HouseholdSync)
        .filter(HouseholdSync.user_id == user.id, HouseholdSync.household_id == body.household_id)
        .first()
    )
    badges: list[dict] = []
    active = body.household.get("members", [{}])[0].get("id", "")
    badges = evaluate_after_task(body.household, active)

    if not row:
        row = HouseholdSync(
            user_id=user.id,
            household_id=body.household_id,
            payload_json=json.dumps(body.household),
            street_json=json.dumps(body.street or {}),
            client_rev=body.client_rev,
            updated_at=utcnow(),
        )
        db.add(row)
    else:
        if body.client_rev < row.client_rev:
            raise HTTPException(status_code=409, detail="Stale client revision")
        row.payload_json = json.dumps(body.household)
        row.street_json = json.dumps(body.street or {})
        row.client_rev = body.client_rev
        row.updated_at = utcnow()
    db.commit()
    db.refresh(row)
    return SyncPushResponse(server_rev=row.client_rev, badges=badges)


@router.get("/pull", response_model=SyncPullResponse)
async def pull_sync(
    household_id: str,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    row = (
        db.query(HouseholdSync)
        .filter(HouseholdSync.user_id == user.id, HouseholdSync.household_id == household_id)
        .first()
    )
    if not row:
        return SyncPullResponse(household=None, street=None, server_rev=0)
    return SyncPullResponse(
        household=json.loads(row.payload_json),
        street=json.loads(row.street_json) if row.street_json else None,
        server_rev=row.client_rev,
    )