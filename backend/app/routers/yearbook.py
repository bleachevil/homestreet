from fastapi import APIRouter, Depends
from fastapi.responses import Response
from sqlalchemy.orm import Session
import json

from app.db import get_db
from app.models_db import HouseholdSync, User
from app.services.auth import get_current_user
from app.services.yearbook_pdf import build_yearbook_pdf

router = APIRouter(prefix="/yearbook", tags=["yearbook"])


@router.get("/{household_id}.pdf")
async def yearbook_pdf(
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
        return Response(status_code=404)
    payload = json.loads(row.payload_json)
    name = payload.get("name") or "Our Home"
    pdf = build_yearbook_pdf(name, payload)
    return Response(
        content=pdf,
        media_type="application/pdf",
        headers={"Content-Disposition": f'attachment; filename="yearbook-{household_id}.pdf"'},
    )