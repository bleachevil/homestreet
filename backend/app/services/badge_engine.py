"""Server-only hidden badge evaluation — conditions never returned to clients."""

from __future__ import annotations

import json
from pathlib import Path
from typing import Any

_RULES_PATH = Path(__file__).resolve().parents[2] / "server" / "hidden_badge_seed.json"
# parents[2] = backend/


def load_rules() -> list[dict[str, Any]]:
    if not _RULES_PATH.exists():
        return []
    data = json.loads(_RULES_PATH.read_text(encoding="utf-8"))
    return data.get("badges", [])


def evaluate_after_task(household_payload: dict, member_id: str) -> list[dict[str, str]]:
    """Return newly earned badges as {badgeId, titleKey, tier} — no condition leaks."""
    earned: list[dict[str, str]] = []
    members = household_payload.get("members") or []
    member = next((m for m in members if m.get("id") == member_id), None)
    if not member:
        return earned
    existing = set(member.get("earnedBadgeIds") or [])

    verified_count = sum(
        1
        for t in household_payload.get("tasks") or []
        if t.get("status") == "verified" and t.get("assigneeMemberId") == member_id
    )

    for rule in load_rules():
        bid = rule.get("id")
        if not bid or bid in existing:
            continue
        trigger = rule.get("trigger")
        if trigger == "first_task_verified" and verified_count >= 1:
            earned.append(
                {
                    "badgeId": bid,
                    "titleKey": rule.get("titleKey", f"badge_{bid}"),
                    "tier": rule.get("tier", "bronze"),
                }
            )
    return earned