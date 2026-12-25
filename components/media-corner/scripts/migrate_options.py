#!/usr/bin/env python3
"""Move the options, list and progress of Media Corner 1.x to where 2.x reads them. Safe to run every time."""
import json
import os
from pathlib import Path
import shutil
import sys

from save_secrets import save_secret, secrets_path


def read(path: Path) -> dict:
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return {}
    return data if isinstance(data, dict) else {}


def write(path: Path, data: dict) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_name(path.name + ".tmp")
    tmp.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    os.replace(tmp, path)


def migrate_options(path: Path, secrets: Path) -> bool:
    old = read(path)
    if "sources" not in old and "subtitleApiKey" not in old:
        return False
    backup = path.with_name("media-corner-1.x.json")
    if not backup.exists():
        shutil.copyfile(path, backup)
        os.chmod(backup, 0o600)
    new = {k: old[k] for k in ("subtitleLanguage", "subtitleAutoSelect", "sourcesJson") if k in old}
    if "sourcesJson" not in new:
        try:
            sources = json.loads(old.get("sources") or "[]")
        except (TypeError, ValueError):
            sources = []
        if isinstance(sources, dict):
            sources = sources.get("sources", [])
        new["sourcesJson"] = json.dumps({"schemaVersion": 1, "sources": sources if isinstance(sources, list) else []})
    key = str(old.get("subtitleApiKey") or "").strip()
    if key:
        save_secret(secrets, "openSubtitlesKey", key)
    write(path, new)
    return True


def item_of(key: str, entry: dict) -> dict:
    kind, _, rest = key.partition(":")
    show = entry.get("show") if isinstance(entry.get("show"), dict) else {}
    source = {**show, **{k: entry[k] for k in ("id", "kind", "title", "type", "film") if k in entry}}
    return {"id": source.get("id") or rest.split(":")[0], "kind": source.get("kind") or kind,
            "title": str(source.get("title") or ""), "image": str(source.get("image") or ""),
            "banner": str(source.get("banner") or ""), "type": str(source.get("type") or "")}


def migrate_profile(state: Path) -> bool:
    target = state / "media-corner-profiles.json"
    if target.exists():
        return False
    saved = read(state / "media-corner-watchlist.json")
    progress = read(state / "media-corner-progress.json")
    if not saved and not progress:
        return False
    watchlist, watching = {}, {}
    for key, entry in saved.items():
        if isinstance(entry, dict):
            watchlist[key] = {"at": entry.get("addedAt", 0), "item": item_of(key, entry)}
    for key, entry in progress.items():
        if isinstance(entry, dict) and entry.get("position"):
            watching[key] = {"position": entry["position"], "duration": entry.get("duration", 0),
                             "at": entry.get("at", 0), "item": item_of(key, entry), "episode": entry.get("episode")}
    seen = {k: True for k, v in read(state / "media-corner-seen.json").items() if v}
    write(target, {"schemaVersion": 2, "activeId": "default", "profiles": [
        {"id": "default", "name": "Main", "watchlist": watchlist, "watchProgress": watching, "seenMarks": seen}]})
    return True


def main() -> None:
    if len(sys.argv) != 3:
        raise ValueError("usage: migrate_options.py OPTIONS_FILE STATE_DIR")
    print(json.dumps({"options": migrate_options(Path(sys.argv[1]), secrets_path()),
                      "profile": migrate_profile(Path(sys.argv[2]))}))


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError) as exc:
        print("Could not bring over the 1.x data: " + str(exc), file=sys.stderr)
        sys.exit(1)
