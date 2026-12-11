# Phase 0 — §19 pilot operations

1. Enroll each real household when they finish onboarding (app calls `POST /pilot/enroll`).
2. Log daily: `POST /pilot/event` with `event_type: active_day`.
3. After week 3: log `willingness_deposit` when a family pays a real \$5 hold.
4. Log parent confirm burden: `confirm_batch` with `{"seconds": <seconds>}` from the Today tab.
5. Review gates: `GET /pilot/dashboard` with header `X-Pilot-Admin: <PILOT_ADMIN_TOKEN>`.

Score **household** and **solo** cohorts separately (never average solo into household).