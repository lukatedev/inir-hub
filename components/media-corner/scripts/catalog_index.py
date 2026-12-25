#!/usr/bin/env python3
"""Standard-library catalog indexer for OPDS, RSS/Atom, JSON catalogs, Suwayomi, local folders, and official platform feeds (YouTube, Twitch, Kick)."""
import ipaddress
import json
import os
from pathlib import Path
import signal
import socket
import sys
import urllib.error
import urllib.parse
import urllib.request
import xml.etree.ElementTree as ET

USER_AGENT = "iNiR-Media-Corner/2.0"
MAX_BYTES = 2 * 1024 * 1024
TIMEOUT_SEC = 10

VIDEO_EXTS = {".mp4", ".mkv", ".webm", ".avi", ".mov", ".m4v"}
MANGA_EXTS = {".cbz"}
BOOK_EXTS = {".epub", ".txt", ".md"}


def load_secrets() -> dict:
    cfg = Path(os.environ.get("XDG_CONFIG_HOME", str(Path.home() / ".config")))
    path = cfg / "inir" / "plugins" / "media-corner-secrets.json"
    if not path.exists():
        return {}
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
        return data if isinstance(data, dict) else {}
    except (OSError, ValueError):
        return {}


def is_safe_url(url: str, allow_local: bool = False) -> bool:
    parsed = urllib.parse.urlparse(str(url or "").strip())
    if allow_local:
        if parsed.scheme not in ("http", "https"):
            return False
        return bool(parsed.hostname)
    if parsed.scheme != "https" or not parsed.hostname:
        return False
    host = parsed.hostname.lower()
    if host in ("localhost",) or host.endswith(".localhost"):
        return False
    try:
        infos = socket.getaddrinfo(host, parsed.port or 443, type=socket.SOCK_STREAM)
    except OSError:
        return False
    for info in infos:
        addr = info[4][0]
        try:
            ip = ipaddress.ip_address(addr)
        except ValueError:
            return False
        if ip.is_private or ip.is_loopback or ip.is_link_local or ip.is_multicast or ip.is_reserved:
            return False
    return True


def fetch_bytes(url: str, headers: dict | None = None, allow_local: bool = False) -> bytes:
    if not is_safe_url(url, allow_local=allow_local):
        raise ValueError("Blocked unsafe or non-HTTPS URL")
    req_headers = {"User-Agent": USER_AGENT, "Accept": "application/json, application/atom+xml, application/xml, text/xml"}
    if headers:
        req_headers.update(headers)
    req = urllib.request.Request(url, headers=req_headers)
    with urllib.request.urlopen(req, timeout=TIMEOUT_SEC) as resp:
        raw = resp.read(MAX_BYTES + 1)
        if len(raw) > MAX_BYTES:
            raise ValueError("Response exceeded size limit")
        return raw


def _tag_local(tag: str) -> str:
    return tag.split("}", 1)[-1].lower() if "}" in tag else tag.lower()


def parse_atom_or_rss(xml_bytes: bytes, source_name: str, default_kind: str = "video", platform: str = "") -> list:
    items = []
    try:
        root = ET.fromstring(xml_bytes)
    except ET.ParseError:
        return items

    root_name = _tag_local(root.tag)
    entries = []
    if root_name == "feed":
        entries = [el for el in root if _tag_local(el.tag) == "entry"]
    else:
        for ch in root.iter():
            if _tag_local(ch.tag) == "item":
                entries.append(ch)

    for idx, entry in enumerate(entries[:40]):
        title = ""
        summary = ""
        link = ""
        epub_url = ""
        thumb = ""
        entry_id = ""
        author = ""
        published = ""

        for child in entry:
            name = _tag_local(child.tag)
            txt = (child.text or "").strip()
            if name == "title" and not title:
                title = txt
            elif name in ("summary", "description") and not summary:
                summary = txt[:320]
            elif name in ("id", "guid") and not entry_id:
                entry_id = txt
            elif name in ("published", "pubdate", "updated") and not published:
                published = txt[:10]
            elif name == "author":
                if txt:
                    author = txt
                else:
                    for sub in child:
                        if _tag_local(sub.tag) == "name" and sub.text:
                            author = sub.text.strip()
            elif name == "link":
                href = child.attrib.get("href", "") or txt
                ltype = child.attrib.get("type", "").lower()
                rel = child.attrib.get("rel", "").lower()
                if "epub" in ltype and href:
                    epub_url = href
                elif ("image" in ltype or "image" in rel or "thumbnail" in rel) and href and not thumb:
                    thumb = href
                elif href and not link and (not rel or rel == "alternate"):
                    link = href
            elif name == "enclosure":
                href = child.attrib.get("url", "")
                ltype = child.attrib.get("type", "").lower()
                if "epub" in ltype:
                    epub_url = href
                elif "image" in ltype and not thumb:
                    thumb = href
                elif href and not link:
                    link = href
            elif name == "group":
                for sub in child:
                    sname = _tag_local(sub.tag)
                    if sname == "thumbnail" and sub.attrib.get("url") and not thumb:
                        thumb = sub.attrib["url"]
                    elif sname == "description" and sub.text and not summary:
                        summary = sub.text.strip()[:320]
            elif name == "thumbnail" and child.attrib.get("url") and not thumb:
                thumb = child.attrib["url"]

        if not title:
            continue
        kind = "book" if epub_url else default_kind
        item = {
            "id": entry_id or f"{source_name}:{idx}",
            "kind": kind,
            "title": title[:140],
            "image": thumb,
            "banner": thumb,
            "description": summary,
            "year": published[:4] if published else "",
            "score": 0,
            "genres": [platform or source_name],
            "authors": [author] if author else [source_name],
            "type": platform.capitalize() if platform else source_name,
            "sourceType": platform or "feed",
            "streamPageUrl": link if kind == "video" else "",
            "epubUrl": epub_url,
            "url": link,
        }
        items.append(item)
    return items


def parse_json_catalog(raw_bytes: bytes, source_name: str, default_kind: str) -> list:
    try:
        data = json.loads(raw_bytes.decode("utf-8", errors="replace"))
    except ValueError:
        return []
    entries = data if isinstance(data, list) else data.get("items") or data.get("metas") or data.get("results") or []
    if not isinstance(entries, list):
        return []
    out = []
    for idx, entry in enumerate(entries[:60]):
        if not isinstance(entry, dict):
            continue
        title = str(entry.get("title") or entry.get("name") or "").strip()
        if not title:
            continue
        out.append({
            "id": str(entry.get("id") or f"{source_name}:{idx}"),
            "kind": str(entry.get("kind") or entry.get("type") or default_kind),
            "title": title[:140],
            "image": str(entry.get("image") or entry.get("poster") or entry.get("cover") or ""),
            "banner": str(entry.get("banner") or entry.get("background") or entry.get("image") or ""),
            "description": str(entry.get("description") or "")[:400],
            "year": str(entry.get("year") or ""),
            "score": float(entry.get("score") or 0),
            "genres": entry.get("genres") if isinstance(entry.get("genres"), list) else [source_name],
            "type": source_name,
            "sourceType": "json-catalog",
            "directUrl": str(entry.get("streamUrl") or entry.get("directUrl") or ""),
            "epubUrl": str(entry.get("epubUrl") or ""),
        })
    return out


def scan_local_folder(folder_path: str, source_name: str) -> list:
    root = Path(folder_path).expanduser().resolve()
    if not root.is_dir():
        return []
    out = []
    count = 0
    for dirpath, _dirnames, filenames in os.walk(root):
        for fname in sorted(filenames):
            if count >= 120:
                return out
            fpath = Path(dirpath) / fname
            ext = fpath.suffix.lower()
            if ext in VIDEO_EXTS:
                kind = "movie"
            elif ext in MANGA_EXTS:
                kind = "manga"
            elif ext in BOOK_EXTS:
                kind = "book"
            else:
                continue
            count += 1
            out.append({
                "id": "local:" + str(fpath),
                "kind": kind,
                "title": fpath.stem.replace("_", " ").replace(".", " ").strip()[:140],
                "image": "",
                "banner": "",
                "description": str(fpath.name),
                "year": "",
                "score": 0,
                "genres": [source_name, "Local"],
                "type": ext.lstrip(".").upper(),
                "sourceType": "local-folder",
                "localPath": str(fpath),
            })
    return out


def fetch_suwayomi(base_url: str, source_name: str) -> list:
    api_url = base_url.rstrip("/") + "/api/v1/category/0"
    raw = fetch_bytes(api_url, allow_local=True)
    data = json.loads(raw.decode("utf-8", errors="replace"))
    if not isinstance(data, list):
        return []
    out = []
    for item in data[:60]:
        if not isinstance(item, dict):
            continue
        mid = item.get("id")
        thumb = str(item.get("thumbnailUrl") or "")
        if thumb.startswith("/"):
            thumb = base_url.rstrip("/") + thumb
        out.append({
            "id": f"suwayomi:{mid}",
            "kind": "manga",
            "title": str(item.get("title") or "Manga")[:140],
            "image": thumb,
            "banner": thumb,
            "description": str(item.get("description") or "")[:400],
            "year": "",
            "score": 0,
            "genres": item.get("genre") if isinstance(item.get("genre"), list) else [source_name],
            "authors": [str(item.get("author") or "")] if item.get("author") else [],
            "type": "Suwayomi",
            "sourceType": "suwayomi",
            "sourceUrl": base_url.rstrip("/"),
        })
    return out


def fetch_platforms(channels: list) -> dict:
    secrets = load_secrets()
    items = []
    errors = []

    # 1. YouTube zero-key official RSS subscriptions per profile
    for ch in channels:
        if not isinstance(ch, dict):
            continue
        platform = str(ch.get("platform") or "")
        cid = str(ch.get("channelId") or "").strip()
        handle = str(ch.get("handle") or "").strip().lstrip("@")
        name = str(ch.get("name") or handle or cid)

        if platform == "youtube" and cid.startswith("UC"):
            try:
                rss_url = f"https://www.youtube.com/feeds/videos.xml?channel_id={urllib.parse.quote(cid)}"
                raw = fetch_bytes(rss_url)
                items.extend(parse_atom_or_rss(raw, name, default_kind="video", platform="youtube")[:8])
            except (OSError, ValueError) as exc:
                errors.append(f"YouTube ({name}): {exc}")

        elif platform == "twitch" and handle:
            if secrets.get("twitchClientId") and secrets.get("twitchToken"):
                try:
                    t_url = f"https://api.twitch.tv/helix/streams?user_login={urllib.parse.quote(handle.lower())}"
                    raw = fetch_bytes(t_url, headers={
                        "Client-Id": secrets["twitchClientId"],
                        "Authorization": "Bearer " + secrets["twitchToken"],
                    })
                    payload = json.loads(raw.decode("utf-8", errors="replace"))
                    for st in (payload.get("data") or []):
                        thumb = str(st.get("thumbnail_url") or "").replace("{width}", "640").replace("{height}", "360")
                        items.append({
                            "id": "twitch:" + str(st.get("id") or handle),
                            "kind": "video",
                            "isLive": True,
                            "viewers": int(st.get("viewer_count") or 0),
                            "title": str(st.get("title") or st.get("user_name") or handle),
                            "image": thumb,
                            "banner": thumb,
                            "description": str(st.get("game_name") or ""),
                            "genres": ["Twitch", str(st.get("game_name") or "Live")],
                            "authors": [str(st.get("user_name") or handle)],
                            "type": "Twitch Live",
                            "sourceType": "twitch",
                            "streamPageUrl": f"https://www.twitch.tv/{urllib.parse.quote(handle.lower())}",
                        })
                except (OSError, ValueError) as exc:
                    errors.append(f"Twitch ({handle}): {exc}")
            else:
                # Even without API credentials, surface a direct quick-watch card for the user's followed handle
                items.append({
                    "id": "twitch:" + handle.lower(),
                    "kind": "video",
                    "isLive": False,
                    "title": name,
                    "image": "",
                    "banner": "",
                    "description": "Connect Twitch Client ID & Token in Sources for live status",
                    "genres": ["Twitch"],
                    "authors": [name],
                    "type": "Twitch Channel",
                    "sourceType": "twitch",
                    "streamPageUrl": f"https://www.twitch.tv/{urllib.parse.quote(handle.lower())}",
                })

        elif platform == "kick" and handle:
            items.append({
                "id": "kick:" + handle.lower(),
                "kind": "video",
                "isLive": False,
                "title": name,
                "image": "",
                "banner": "",
                "description": "Kick channel — opens via streamlink/yt-dlp",
                "genres": ["Kick"],
                "authors": [name],
                "type": "Kick Channel",
                "sourceType": "kick",
                "streamPageUrl": f"https://kick.com/{urllib.parse.quote(handle.lower())}",
            })

    # 2. Optional YouTube Data API v3 popular videos when user supplies their own key
    if secrets.get("youtubeApiKey") and not any(it.get("sourceType") == "youtube" for it in items):
        try:
            yt_url = (
                "https://www.googleapis.com/youtube/v3/videos?part=snippet&chart=mostPopular&maxResults=12&key="
                + urllib.parse.quote(secrets["youtubeApiKey"])
            )
            raw = fetch_bytes(yt_url)
            payload = json.loads(raw.decode("utf-8", errors="replace"))
            for vid in (payload.get("items") or []):
                sn = vid.get("snippet") or {}
                thumbs = sn.get("thumbnails") or {}
                thumb = (thumbs.get("high") or thumbs.get("medium") or {}).get("url", "")
                vid_id = str(vid.get("id") or "")
                if not vid_id:
                    continue
                items.append({
                    "id": "yt:" + vid_id,
                    "kind": "video",
                    "title": str(sn.get("title") or ""),
                    "image": thumb,
                    "banner": thumb,
                    "description": str(sn.get("description") or "")[:320],
                    "year": str(sn.get("publishedAt") or "")[:4],
                    "genres": ["YouTube"],
                    "authors": [str(sn.get("channelTitle") or "YouTube")],
                    "type": "YouTube",
                    "sourceType": "youtube",
                    "streamPageUrl": f"https://www.youtube.com/watch?v={urllib.parse.quote(vid_id)}",
                })
        except (OSError, ValueError) as exc:
            errors.append(f"YouTube API: {exc}")

    return {"items": items, "error": " · ".join(errors[:2])}


def fetch_custom_sources(sources: list) -> dict:
    items = []
    errors = []
    for src in sources:
        if not isinstance(src, dict) or not src.get("on", True):
            continue
        stype = str(src.get("type") or "")
        name = str(src.get("alias") or src.get("name") or stype)
        category = str(src.get("category") or "movie")
        default_kind = category if category != "all" else ("book" if stype == "opds" else "movie")
        allow_local = bool(src.get("allowLocal"))
        try:
            if stype == "local-folder":
                items.extend(scan_local_folder(str(src.get("path") or ""), name))
            elif stype == "suwayomi":
                items.extend(fetch_suwayomi(str(src.get("url") or ""), name))
            elif stype in ("opds", "rss"):
                raw = fetch_bytes(str(src.get("url") or ""), allow_local=allow_local)
                items.extend(parse_atom_or_rss(raw, name, default_kind=default_kind))
            elif stype == "json-catalog":
                raw = fetch_bytes(str(src.get("url") or ""), allow_local=allow_local)
                items.extend(parse_json_catalog(raw, name, default_kind=default_kind))
        except (OSError, ValueError) as exc:
            errors.append(f"{name}: {exc}")
    return {"items": items, "error": " · ".join(errors[:2])}


def main() -> None:
    mode = sys.argv[1] if len(sys.argv) > 1 else ""
    payload = json.loads(sys.stdin.readline() or "{}")
    if mode == "platforms":
        print(json.dumps(fetch_platforms(payload.get("channels") or [])))
    elif mode == "sources":
        print(json.dumps(fetch_custom_sources(payload.get("sources") or [])))
    else:
        raise ValueError("Unknown mode")


if __name__ == "__main__":
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(1))
    try:
        main()
    except (OSError, ValueError) as exc:
        print(json.dumps({"items": [], "error": str(exc)}))
        sys.exit(0)
