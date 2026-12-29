"""Fire-and-forget push notifications via ntfy (Phase 7 heartbeat/failure ping).

Set NTFY_URL to a full topic URL, e.g. https://ntfy.sh/perch-long-random-topic-name
Leave it unset and every call becomes a silent no-op, so the pipeline runs
fine without monitoring configured.
"""
from __future__ import annotations

import logging
import os

import requests

log = logging.getLogger("notify")

NTFY_URL = os.getenv("NTFY_URL", "").strip()
_TIMEOUT = 8


def push(message: str, *, title: str | None = None, priority: str = "default",
         tags: str | None = None) -> None:
    """Send a notification. Never raises — monitoring must not crash the app."""
    if not NTFY_URL:
        return
    headers: dict[str, str | bytes] = {"Priority": priority}
    if title:
        # HTTP headers default to Latin-1, which has no emoji. ntfy reads UTF-8.
        headers["Title"] = title.encode("utf-8")
    if tags:
        headers["Tags"] = tags
    try:
        requests.post(NTFY_URL, data=message.encode("utf-8"),
                      headers=headers, timeout=_TIMEOUT)
    except Exception as exc:  # noqa: BLE001 — deliberately swallow
        log.warning("ntfy push failed: %s", exc)


def heartbeat(service: str, detail: str = "") -> None:
    push(f"{service} ok {detail}".strip(), title="🐦 feeder heartbeat",
         priority="min", tags="green_circle")


def failure(service: str, detail: str) -> None:
    push(f"{service}: {detail}", title="⚠️ feeder problem",
         priority="high", tags="rotating_light")
