# Our Home / Homestreet

Monorepo: **Flutter iOS-first app** + **FastAPI Cloud Run backend** for household sync, media, yearbook PDF, Phase 0 pilot metrics, Sign in with Apple, and HealthKit.

## Git remote

```bash
git remote add origin https://github.com/bleachevil/homestreet.git
```

## Run app in Xcode (easiest)

```bash
/Users/jeff/Projects/homelife/scripts/open_xcode.sh
```

In Xcode: scheme **Runner** → pick an **iPhone simulator** → **⌘R**.

Details: [ios/XCODE.md](ios/XCODE.md)

## Run app (Flutter CLI)

```bash
export PATH="$HOME/flutter/bin:$PATH"
flutter pub get
flutter run -d ios --dart-define=API_BASE=http://127.0.0.1:8080
```

1. **Sign in** (Apple, or **Dev sign-in** in debug against mock auth).
2. Solo / household setup or **demo household** (PIN `1234`).

Enable **Sign in with Apple** + **HealthKit** capabilities in Xcode (`Runner/Runner.entitlements`).

## Run API locally

```bash
cd backend
python3 -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
cp .env.example .env
uvicorn app.main:app --reload --port 8080
```

- Sync: `POST /sync/push`, `GET /sync/pull`
- Media: `POST /media/photos`, `POST /media/stories`
- Yearbook: `GET /yearbook/{household_id}.pdf`
- Pilot §19: `POST /pilot/enroll`, `POST /pilot/event`, dashboard `GET /pilot/dashboard` + header `X-Pilot-Admin: pilot-dev-token`
- Account deletion: `DELETE /auth/account` (in-app Settings)

Deploy: see [backend/DEPLOY.md](backend/DEPLOY.md) and `.github/workflows/deploy-cloud-run.yml`.

## IAP (Phase 1)

Product IDs in `assets/data/iap_products.json` — create matching non-consumables in App Store Connect (`pack_season_winter`, `pack_nursery`, `founder_lifetime`).

## Pets

DailyCheer sitting sprites live in `assets/pets/stills/` (from DailyCheer/Uply art).