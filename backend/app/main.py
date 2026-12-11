from pathlib import Path

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import HTMLResponse

from app.config import get_settings
from app.db import init_db
from app.routers.auth import router as auth_router
from app.routers.media import router as media_router
from app.routers.pilot import router as pilot_router
from app.routers.sync import router as sync_router
from app.routers.yearbook import router as yearbook_router

settings = get_settings()
init_db()

app = FastAPI(title="Homestreet API", version="0.1.0")
origins = [o.strip() for o in settings.cors_origins.split(",") if o.strip()]
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"] if origins == ["*"] else origins,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(auth_router)
app.include_router(sync_router)
app.include_router(media_router)
app.include_router(yearbook_router)
app.include_router(pilot_router)


@app.get("/health")
async def health():
    return {"status": "ok", "service": "homestreet-api"}


@app.get("/account-delete", response_class=HTMLResponse)
async def account_delete_page():
    return HTMLResponse(
        """<!DOCTYPE html><html lang="en"><head><meta charset="utf-8"/>
<title>Delete your Our Home account</title></head><body>
<h1>Delete account</h1>
<p>In the app: Settings → Delete account. Or use in-app Sign in with Apple then confirm deletion.</p>
<p>Contact: support@example.com</p>
</body></html>"""
    )


@app.get("/privacy", response_class=HTMLResponse)
async def privacy():
    return HTMLResponse("<html><body><h1>Privacy</h1><p>Health data stays per-member; no ads; child profiles have no login.</p></body></html>")