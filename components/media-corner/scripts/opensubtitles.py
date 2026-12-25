#!/usr/bin/env python3
"""Standard-library OpenSubtitles REST API v1 search and download helper using the user's 0600 API key."""
import json
import os
from pathlib import Path
import signal
import sys
import urllib.error
import urllib.parse
import urllib.request

API_BASE = "https://api.opensubtitles.com/api/v1"
USER_AGENT = "iNiR-Media-Corner v2.0"
TIMEOUT_SEC = 12
MAX_BYTES = 2 * 1024 * 1024


def load_key() -> str:
    cfg = Path(os.environ.get("XDG_CONFIG_HOME", str(Path.home() / ".config")))
    path = cfg / "inir" / "plugins" / "media-corner-secrets.json"
    if not path.exists():
        return ""
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
        return str(data.get("openSubtitlesKey") or "").strip()
    except (OSError, ValueError):
        return ""


def _req(url: str, key: str, body: dict | None = None) -> dict:
    headers = {
        "Api-Key": key,
        "User-Agent": USER_AGENT,
        "Accept": "application/json",
    }
    data = None
    if body is not None:
        headers["Content-Type"] = "application/json"
        data = json.dumps(body).encode("utf-8")
    req = urllib.request.Request(url, data=data, headers=headers)
    with urllib.request.urlopen(req, timeout=TIMEOUT_SEC) as resp:
        raw = resp.read(MAX_BYTES + 1)
        if len(raw) > MAX_BYTES:
            raise ValueError("Response too large")
        return json.loads(raw.decode("utf-8", errors="replace"))


def search(query_text: str, imdb_id: str, lang: str, season: str, episode: str) -> dict:
    key = load_key()
    if not key:
        return {"error": "Add your OpenSubtitles API key in Settings -> Player", "subtitles": []}
    params = {}
    clean_imdb = str(imdb_id or "").strip().lstrip("t")
    if clean_imdb.isdigit():
        params["imdb_id"] = clean_imdb
    elif query_text:
        params["query"] = str(query_text).strip()[:120]
    else:
        return {"error": "Missing title or IMDb ID", "subtitles": []}

    lang_map = {"eng": "en", "spa": "es", "por": "pt-br", "fre": "fr", "jpn": "ja", "deu": "de", "ita": "it"}
    clean_lang = str(lang or "en").lower()
    params["languages"] = lang_map.get(clean_lang, clean_lang[:5])
    if str(season or "").isdigit() and int(season) > 0:
        params["season_number"] = int(season)
    if str(episode or "").isdigit() and int(episode) > 0:
        params["episode_number"] = int(episode)

    url = API_BASE + "/subtitles?" + urllib.parse.urlencode(params)
    try:
        payload = _req(url, key)
    except urllib.error.HTTPError as exc:
        if exc.code == 401:
            return {"error": "Invalid OpenSubtitles API key", "subtitles": []}
        if exc.code == 429:
            return {"error": "OpenSubtitles rate limit reached; try again shortly", "subtitles": []}
        return {"error": f"OpenSubtitles HTTP {exc.code}", "subtitles": []}
    except (OSError, ValueError) as exc:
        return {"error": str(exc), "subtitles": []}

    out = []
    for item in (payload.get("data") or [])[:25]:
        attrs = item.get("attributes") or {}
        files = attrs.get("files") or []
        if not files or not files[0].get("file_id"):
            continue
        release = str(attrs.get("release") or files[0].get("file_name") or "Subtitle")
        out.append({
            "fileId": int(files[0]["file_id"]),
            "name": release[:84],
            "lang": str(attrs.get("language") or params["languages"]),
            "downloads": int(attrs.get("download_count") or 0),
            "source": "OpenSubtitles",
        })
    return {"subtitles": out, "error": ""}


def download(file_id: int) -> dict:
    key = load_key()
    if not key:
        return {"error": "Add your OpenSubtitles API key in Settings -> Player"}
    try:
        payload = _req(API_BASE + "/download", key, {"file_id": int(file_id)})
        link = str(payload.get("link") or "")
        if not link.startswith("https://"):
            return {"error": "No subtitle download link returned"}
        req = urllib.request.Request(link, headers={"User-Agent": USER_AGENT})
        with urllib.request.urlopen(req, timeout=TIMEOUT_SEC) as resp:
            raw = resp.read(MAX_BYTES + 1)
            if len(raw) > MAX_BYTES:
                return {"error": "Subtitle file too large"}
            return {"text": raw.decode("utf-8", errors="replace"), "url": link, "error": ""}
    except urllib.error.HTTPError as exc:
        if exc.code == 406:
            return {"error": "Daily OpenSubtitles download quota reached"}
        return {"error": f"OpenSubtitles HTTP {exc.code}"}
    except (OSError, ValueError) as exc:
        return {"error": str(exc)}


def main() -> None:
    if len(sys.argv) < 2:
        raise ValueError("Missing action")
    action = sys.argv[1]
    if action == "search":
        payload = json.loads(sys.stdin.readline() or "{}")
        print(json.dumps(search(
            payload.get("query", ""),
            payload.get("imdbId", ""),
            payload.get("lang", "en"),
            payload.get("season", ""),
            payload.get("episode", ""),
        )))
        return
    if action == "download" and len(sys.argv) >= 3:
        print(json.dumps(download(int(sys.argv[2]))))
        return
    raise ValueError("Unknown action")


if __name__ == "__main__":
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(1))
    try:
        main()
    except (OSError, ValueError) as exc:
        print(json.dumps({"error": str(exc)}))
        sys.exit(0)
