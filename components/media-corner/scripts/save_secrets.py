#!/usr/bin/env python3
"""Store and inspect private Media Corner API credentials with 0600 permissions."""
import json
import os
from pathlib import Path
import signal
import sys

ALLOWED_KEYS = {
    "youtubeApiKey",
    "twitchClientId",
    "twitchToken",
    "kickToken",
    "openSubtitlesKey",
}


def secrets_path() -> Path:
    cfg = Path(os.environ.get("XDG_CONFIG_HOME", str(Path.home() / ".config")))
    return cfg / "inir" / "plugins" / "media-corner-secrets.json"


def load_secrets(path: Path) -> dict:
    if not path.exists():
        return {}
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
        return data if isinstance(data, dict) else {}
    except (OSError, ValueError):
        return {}


def save_secret(path: Path, key: str, value: str) -> None:
    if key not in ALLOWED_KEYS:
        raise ValueError("Unsupported credential key")
    data = load_secrets(path)
    clean = str(value or "").strip()
    if clean:
        data[key] = clean[:4096]
    else:
        data.pop(key, None)

    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_name("media-corner-secrets.tmp")
    created = False
    try:
        if tmp.exists():
            tmp.unlink()
        fd = os.open(tmp, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
        created = True
        with os.fdopen(fd, "w", encoding="utf-8") as fh:
            json.dump(data, fh, ensure_ascii=False, indent=2)
            fh.write("\n")
        os.replace(tmp, path)
        os.chmod(path, 0o600)
    finally:
        if created and tmp.exists():
            tmp.unlink()


def status_map(path: Path) -> dict:
    data = load_secrets(path)
    return {k: bool(str(data.get(k, "")).strip()) for k in sorted(ALLOWED_KEYS)}


def main() -> None:
    path = secrets_path()
    mode = sys.argv[1] if len(sys.argv) > 1 else "--status"
    if mode == "--status":
        print(json.dumps(status_map(path)))
        return
    if mode == "--set":
        raw = sys.stdin.readline()
        payload = json.loads(raw)
        if not isinstance(payload, dict):
            raise ValueError("Expected JSON object")
        save_secret(path, str(payload.get("key", "")), str(payload.get("value", "")))
        print(json.dumps({"ok": True}))
        return
    raise ValueError("Unknown mode")


if __name__ == "__main__":
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(1))
    try:
        main()
    except (OSError, ValueError, UnicodeError) as exc:
        print("Media Corner secrets: " + str(exc), file=sys.stderr)
        sys.exit(1)
