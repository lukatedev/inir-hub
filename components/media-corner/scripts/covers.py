#!/usr/bin/env python3
"""Fetches MangaDex covers into the cache under the item's own name: MangaDex answers a plain image request with a web page.

usage: covers.py URL...    prints {"url", "path"} per cover as it lands; the path is empty when it failed
"""
import hashlib
import json
import os
import sys
import time
import urllib.request
from concurrent.futures import ThreadPoolExecutor, as_completed
from pathlib import Path

HOST = "https://uploads.mangadex.org/covers/"
USER_AGENT = "iNiR-Media-Corner/2.0"
MAX_BYTES = 4 * 1024 * 1024
KEEP_DAYS = 30


def folder() -> Path:
    base = Path(os.environ.get("XDG_CACHE_HOME") or Path.home() / ".cache")
    return base / "inir" / "media-corner-covers"


def fetch(url: str, into: Path) -> str:
    if not url.startswith(HOST):
        return ""
    path = into / (hashlib.sha256(url.encode()).hexdigest()[:24] + ".jpg")
    if path.exists():
        path.touch()
        return str(path)
    request = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    try:
        with urllib.request.urlopen(request, timeout=15) as reply:
            if not reply.headers.get("Content-Type", "").startswith("image/"):
                return ""
            data = reply.read(MAX_BYTES + 1)
    except OSError as error:
        print(f"{url}: {error}", file=sys.stderr)
        return ""
    if len(data) > MAX_BYTES:
        return ""
    part = path.with_suffix(f".{os.getpid()}.part")
    part.write_bytes(data)
    part.replace(path)
    return str(path)


def prune(into: Path) -> None:
    old = time.time() - KEEP_DAYS * 86400
    for path in into.iterdir():
        if path.stat().st_mtime < old:
            path.unlink(missing_ok=True)


def main() -> None:
    into = folder()
    into.mkdir(parents=True, exist_ok=True)
    prune(into)
    with ThreadPoolExecutor(4) as pool:
        jobs = {pool.submit(fetch, url, into): url for url in sys.argv[1:]}
        for job in as_completed(jobs):
            print(json.dumps({"url": jobs[job], "path": job.result()}), flush=True)


if __name__ == "__main__":
    main()
