from __future__ import annotations

import hashlib
from datetime import datetime, timedelta, timezone
from typing import Any, Optional

import httpx
import jwt
from fastapi import Depends, HTTPException
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from sqlalchemy.orm import Session

from app.config import get_settings
from app.db import get_db
from app.models_db import User

security = HTTPBearer(auto_error=False)


def create_access_token(user_id: int) -> str:
    settings = get_settings()
    expire = datetime.now(timezone.utc) + timedelta(days=settings.jwt_expire_days)
    return jwt.encode({"sub": str(user_id), "exp": expire}, settings.jwt_secret, algorithm="HS256")


def decode_access_token(token: str) -> int:
    settings = get_settings()
    try:
        payload = jwt.decode(token, settings.jwt_secret, algorithms=["HS256"])
        return int(payload["sub"])
    except (jwt.PyJWTError, KeyError, TypeError, ValueError) as exc:
        raise HTTPException(status_code=401, detail="Invalid or expired session") from exc


async def verify_apple_id_token(id_token: str, raw_nonce: Optional[str] = None) -> dict[str, Any]:
    settings = get_settings()
    try:
        header = jwt.get_unverified_header(id_token)
    except jwt.PyJWTError as exc:
        raise HTTPException(status_code=401, detail="Invalid Apple token") from exc
    kid = header.get("kid")
    if not kid:
        raise HTTPException(status_code=401, detail="Invalid Apple token")

    async with httpx.AsyncClient(timeout=15) as client:
        resp = await client.get("https://appleid.apple.com/auth/keys")
    if resp.status_code != 200:
        raise HTTPException(status_code=401, detail="Could not verify Apple token")
    key = next((item for item in resp.json().get("keys", []) if item.get("kid") == kid), None)
    if not key:
        raise HTTPException(status_code=401, detail="Invalid Apple token")

    try:
        public_key = jwt.algorithms.RSAAlgorithm.from_jwk(key)
        data = jwt.decode(
            id_token,
            public_key,
            algorithms=["RS256"],
            audience=settings.apple_bundle_id,
            issuer="https://appleid.apple.com",
        )
    except jwt.PyJWTError as exc:
        raise HTTPException(status_code=401, detail="Invalid Apple token") from exc

    if raw_nonce:
        expected = hashlib.sha256(raw_nonce.encode("utf-8")).hexdigest()
        if data.get("nonce") != expected:
            raise HTTPException(status_code=401, detail="Apple nonce mismatch")

    return {
        "provider_user_id": data.get("sub") or "",
        "email": data.get("email") or "",
        "display_name": "",
    }


def get_current_user(
    credentials: Optional[HTTPAuthorizationCredentials] = Depends(security),
    db: Session = Depends(get_db),
) -> User:
    if not credentials or credentials.scheme.lower() != "bearer":
        raise HTTPException(status_code=401, detail="Missing bearer token")
    user_id = decode_access_token(credentials.credentials)
    user = db.get(User, user_id)
    if not user:
        raise HTTPException(status_code=401, detail="User not found")
    if user.deletion_requested_at:
        raise HTTPException(status_code=403, detail="Account deletion in progress")
    return user