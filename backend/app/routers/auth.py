from __future__ import annotations

from typing import Literal, Optional

from fastapi import APIRouter, Depends, HTTPException, Response
from pydantic import BaseModel, Field
from sqlalchemy.orm import Session

from app.config import get_settings
from app.db import get_db
from app.models_db import User, utcnow
from app.services.auth import create_access_token, get_current_user, verify_apple_id_token

router = APIRouter(prefix="/auth", tags=["auth"])

Provider = Literal["apple"]


class AppleLoginRequest(BaseModel):
    provider: Provider = "apple"
    id_token: Optional[str] = None
    nonce: Optional[str] = Field(default=None, max_length=128)
    display_name: Optional[str] = Field(default=None, max_length=120)
    provider_user_id: Optional[str] = Field(default=None, max_length=128)
    email: Optional[str] = Field(default=None, max_length=254)


class AuthResponse(BaseModel):
    access_token: str
    token_type: str = "bearer"
    email: str
    display_name: str
    is_new_user: bool


class MeResponse(BaseModel):
    email: str
    display_name: str
    deletion_requested_at: Optional[str] = None


@router.post("/apple", response_model=AuthResponse)
async def apple_login(body: AppleLoginRequest, db: Session = Depends(get_db)):
    settings = get_settings()
    if body.id_token:
        profile = await verify_apple_id_token(body.id_token, raw_nonce=body.nonce)
        if body.display_name:
            profile["display_name"] = body.display_name.strip()
    elif settings.auth_allow_mock and body.provider_user_id:
        profile = {
            "provider_user_id": body.provider_user_id.strip(),
            "email": (body.email or "").strip(),
            "display_name": (body.display_name or "Apple user").strip(),
        }
    else:
        raise HTTPException(status_code=400, detail="Apple id_token required")

    key = f"apple:{profile['provider_user_id']}"
    user = db.query(User).filter(User.provider_user_id == key).first()
    created = False
    if not user:
        user = User(
            provider="apple",
            provider_user_id=key,
            email=profile.get("email") or "",
            display_name=profile.get("display_name") or "Apple user",
        )
        db.add(user)
        db.commit()
        db.refresh(user)
        created = True
    token = create_access_token(user.id)
    return AuthResponse(
        access_token=token,
        email=user.email,
        display_name=user.display_name,
        is_new_user=created,
    )


@router.get("/me", response_model=MeResponse)
async def me(user: User = Depends(get_current_user)):
    return MeResponse(
        email=user.email,
        display_name=user.display_name,
        deletion_requested_at=user.deletion_requested_at.isoformat() if user.deletion_requested_at else None,
    )


@router.post("/account/delete-request", status_code=202)
async def request_delete(user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    user.deletion_requested_at = utcnow()
    db.commit()
    return {"status": "cooling_off_started", "days": get_settings().deletion_cooling_days}


@router.delete("/account", status_code=204)
async def delete_account_now(user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    """Immediate delete for in-app flow after confirmation (also clears sync blobs)."""
    from app.models_db import HouseholdSync, PhotoAsset, StoryAsset

    db.query(HouseholdSync).filter(HouseholdSync.user_id == user.id).delete()
    db.query(PhotoAsset).filter(PhotoAsset.uploader_user_id == user.id).delete()
    db.delete(user)
    db.commit()
    return Response(status_code=204)