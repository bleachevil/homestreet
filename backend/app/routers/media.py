from pathlib import Path

from fastapi import APIRouter, Depends, File, Form, HTTPException, UploadFile
from fastapi.responses import FileResponse
from PIL import Image
from sqlalchemy.orm import Session

from app.config import get_settings
from app.db import get_db
from app.models_db import PhotoAsset, StoryAsset, User
from app.services.auth import get_current_user

router = APIRouter(prefix="/media", tags=["media"])

MAX_LONG_EDGE = 1600


def _upload_root() -> Path:
    root = Path(get_settings().upload_dir)
    root.mkdir(parents=True, exist_ok=True)
    return root


@router.post("/photos")
async def upload_photo(
    household_id: str = Form(...),
    audience: str = Form("household"),
    file: UploadFile = File(...),
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    from io import BytesIO

    raw = await file.read()
    if len(raw) > 12_000_000:
        raise HTTPException(status_code=413, detail="File too large")
    img = Image.open(BytesIO(raw)).convert("RGB")
    w, h = img.size
    scale = min(1.0, MAX_LONG_EDGE / max(w, h))
    if scale < 1.0:
        img = img.resize((int(w * scale), int(h * scale)), Image.Resampling.LANCZOS)
    out_path = _upload_root() / "photos" / f"{household_id}_{user.id}_{file.filename or 'photo.jpg'}"
    out_path.parent.mkdir(parents=True, exist_ok=True)
    img.save(out_path, format="JPEG", quality=85, optimize=True)
    rel = str(out_path.relative_to(_upload_root()))
    row = PhotoAsset(
        household_id=household_id,
        uploader_user_id=user.id,
        display_path=rel,
        audience=audience,
    )
    db.add(row)
    db.commit()
    return {"id": row.id, "displayUrl": f"/media/photos/{row.id}"}


@router.get("/photos/{photo_id}")
async def get_photo(photo_id: int, db: Session = Depends(get_db)):
    row = db.get(PhotoAsset, photo_id)
    if not row:
        raise HTTPException(status_code=404)
    path = _upload_root() / row.display_path
    return FileResponse(path)


@router.post("/stories")
async def upload_story(
    household_id: str = Form(...),
    elder_member_id: str = Form(...),
    title: str = Form("Family story"),
    file: UploadFile = File(...),
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    data = await file.read()
    if len(data) > 20_000_000:
        raise HTTPException(status_code=413, detail="Audio too large")
    out_path = _upload_root() / "stories" / f"{household_id}_{elder_member_id}.m4a"
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_bytes(data)
    row = StoryAsset(
        household_id=household_id,
        elder_member_id=elder_member_id,
        title=title[:200],
        audio_path=str(out_path.relative_to(_upload_root())),
    )
    db.add(row)
    db.commit()
    return {"id": row.id, "playUrl": f"/media/stories/{row.id}"}


@router.get("/stories/{story_id}")
async def get_story(story_id: int, db: Session = Depends(get_db)):
    row = db.get(StoryAsset, story_id)
    if not row:
        raise HTTPException(status_code=404)
    return FileResponse(_upload_root() / row.audio_path, media_type="audio/mp4")