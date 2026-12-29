"""Parsing for the classifier's label file, shared so names always match."""
from __future__ import annotations

import re

_INDEX_PREFIX_RE = re.compile(r"^\s*(\d+)[\s,]+(.*)$")
_PAREN_RE = re.compile(r"^(.*?)\s*\((.*)\)\s*$")


def read_labels(text: str) -> dict[int, str]:
    """Map class index to raw label.

    Explicit indices ("964 Cardinalis ...") are trusted, so a missing line
    cannot silently shift every class by one.
    """
    labels: dict[int, str] = {}
    for position, line in enumerate(text.splitlines()):
        line = line.strip()
        if not line:
            continue
        indexed = _INDEX_PREFIX_RE.match(line)
        if indexed:
            labels[int(indexed.group(1))] = indexed.group(2).strip()
        else:
            labels[position] = line
    return labels


def split_label(raw: str) -> tuple[str, str | None]:
    """Turn 'Scientific name (Common Name)' into (common, scientific)."""
    match = _PAREN_RE.match(raw)
    if not match:
        return raw, None
    scientific, common = match.group(1).strip(), match.group(2).strip()
    return common or raw, scientific or None


def is_bird(raw: str) -> bool:
    return bool(raw.strip()) and "background" not in raw.casefold()
