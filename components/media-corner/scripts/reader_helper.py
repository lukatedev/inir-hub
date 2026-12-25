#!/usr/bin/env python3
"""Standard-library reader helper for local CBZ manga archives, EPUB/TXT/MD books, and legal EPUB URLs."""
import hashlib
import html
from html.parser import HTMLParser
import ipaddress
import json
import os
from pathlib import Path
import re
import signal
import socket
import sys
import urllib.parse
import urllib.request
import xml.etree.ElementTree as ET
import zipfile

USER_AGENT = "iNiR-Media-Corner/2.0"
IMAGE_EXTS = {".jpg", ".jpeg", ".png", ".webp", ".gif"}
MAX_EPUB_BYTES = 45 * 1024 * 1024
MAX_EXTRACT_FILES = 500
GUTENBERG_START = re.compile(r"\*\*\*\s*START OF TH[^*]*\*\*\*")
GUTENBERG_END = re.compile(r"\*\*\*\s*END OF TH[^*]*\*\*\*")


class _HtmlToPlainText(HTMLParser):
    def __init__(self):
        super().__init__()
        self.parts = []
        self._skip = False

    def handle_starttag(self, tag, attrs):
        t = tag.lower()
        if t in ("script", "style"):
            self._skip = True
        elif t in ("p", "div", "br", "h1", "h2", "h3", "h4", "li", "blockquote"):
            self.parts.append("\n")

    def handle_endtag(self, tag):
        t = tag.lower()
        if t in ("script", "style"):
            self._skip = False
        elif t in ("p", "h1", "h2", "h3", "h4", "blockquote"):
            self.parts.append("\n")

    def handle_data(self, data):
        if not self._skip:
            self.parts.append(data)

    def text(self) -> str:
        raw = "".join(self.parts)
        raw = re.sub(r"[ \t]+\n", "\n", raw)
        raw = re.sub(r"\n{3,}", "\n\n", raw)
        return raw.strip()


def cache_root() -> Path:
    base = Path(os.environ.get("XDG_CACHE_HOME", str(Path.home() / ".cache")))
    target = base / "inir" / "media-corner-reader"
    target.mkdir(parents=True, exist_ok=True)
    return target


def _natural_key(name: str):
    return [int(tok) if tok.isdigit() else tok.lower() for tok in re.split(r"(\d+)", name)]


def extract_cbz(archive_path: str) -> dict:
    src = Path(archive_path).expanduser().resolve()
    if src.is_dir():
        imgs = [p for p in src.iterdir() if p.is_file() and p.suffix.lower() in IMAGE_EXTS]
        imgs.sort(key=lambda p: _natural_key(p.name))
        return {"pages": [p.as_uri() for p in imgs[:MAX_EXTRACT_FILES]]}

    if not src.is_file() or not zipfile.is_zipfile(src):
        return {"error": "File is not a valid CBZ archive"}

    digest = hashlib.sha256(f"{src}:{src.stat().st_mtime_ns}".encode()).hexdigest()[:16]
    out_dir = cache_root() / f"cbz-{digest}"
    out_dir.mkdir(parents=True, exist_ok=True)

    pages = []
    with zipfile.ZipFile(src, "r") as zf:
        members = [m for m in zf.namelist() if not m.endswith("/") and Path(m).suffix.lower() in IMAGE_EXTS]
        members.sort(key=_natural_key)
        for idx, member in enumerate(members[:MAX_EXTRACT_FILES]):
            ext = Path(member).suffix.lower()
            dest = out_dir / f"page_{idx:04d}{ext}"
            if not dest.exists():
                with zf.open(member) as inp, dest.open("wb") as out:
                    out.write(inp.read(15 * 1024 * 1024))
            pages.append(dest.as_uri())
    return {"pages": pages}


def _extract_epub(epub_path: Path) -> dict:
    if not epub_path.is_file() or not zipfile.is_zipfile(epub_path):
        return {"error": "File is not a valid EPUB archive"}

    chapters = []
    with zipfile.ZipFile(epub_path, "r") as zf:
        names = set(zf.namelist())
        spine_paths = []

        if "META-INF/container.xml" in names:
            try:
                croot = ET.fromstring(zf.read("META-INF/container.xml"))
                opf_path = ""
                for el in croot.iter():
                    if el.tag.endswith("rootfile") and el.attrib.get("full-path"):
                        opf_path = el.attrib["full-path"]
                        break
                if opf_path and opf_path in names:
                    opf_dir = str(Path(opf_path).parent)
                    opf_root = ET.fromstring(zf.read(opf_path))
                    manifest = {}
                    for el in opf_root.iter():
                        if el.tag.endswith("item") and el.attrib.get("id") and el.attrib.get("href"):
                            manifest[el.attrib["id"]] = urllib.parse.unquote(el.attrib["href"])
                    for el in opf_root.iter():
                        if el.tag.endswith("itemref") and el.attrib.get("idref") in manifest:
                            rel = manifest[el.attrib["idref"]]
                            joined = rel if opf_dir in ("", ".") else f"{opf_dir}/{rel}"
                            joined = os.path.normpath(joined).replace("\\", "/")
                            if joined in names:
                                spine_paths.append(joined)
            except (ET.ParseError, KeyError):
                pass

        if not spine_paths:
            spine_paths = sorted(
                [n for n in names if n.lower().endswith((".xhtml", ".html", ".htm"))],
                key=_natural_key,
            )

        for idx, member in enumerate(spine_paths[:150]):
            try:
                raw = zf.read(member).decode("utf-8", errors="replace")
            except KeyError:
                continue
            # Project Gutenberg wraps the book in its licence: the reader opens on the book itself.
            started = GUTENBERG_START.search(raw)
            raw = raw[started.end():] if started else raw
            ended = GUTENBERG_END.search(raw)
            raw = raw[:ended.start()] if ended else raw
            title_match = re.search(r"<h[1-3][^>]*>(.*?)</h[1-3]>", raw, re.IGNORECASE | re.DOTALL)
            parser = _HtmlToPlainText()
            parser.feed(raw[:title_match.start()] + raw[title_match.end():] if title_match else raw)
            body = parser.text()
            if len(body) >= 20:
                ch_title = " ".join(html.unescape(re.sub(r"<[^>]+>", " ", title_match.group(1))).split()) if title_match else ""
                chapters.append({"title": ch_title[:96] or f"Section {idx + 1}", "text": body[:160000]})
            if ended:
                break

    return {"chapters": chapters}


def load_local_book(path_str: str) -> dict:
    src = Path(path_str).expanduser().resolve()
    if not src.is_file():
        return {"error": "Book file not found"}
    ext = src.suffix.lower()
    if ext == ".epub":
        return _extract_epub(src)
    if ext in (".txt", ".md"):
        content = src.read_text(encoding="utf-8", errors="replace")[:500000]
        return {"chapters": [{"title": src.stem, "text": content}]}
    return {"error": "Unsupported book format (supports .epub, .txt, .md)"}


def _is_safe_https(url: str) -> bool:
    parsed = urllib.parse.urlparse(str(url or "").strip())
    if parsed.scheme != "https" or not parsed.hostname:
        return False
    host = parsed.hostname.lower()
    if host == "localhost" or host.endswith(".localhost"):
        return False
    try:
        infos = socket.getaddrinfo(host, parsed.port or 443, type=socket.SOCK_STREAM)
    except OSError:
        return False
    for info in infos:
        try:
            ip = ipaddress.ip_address(info[4][0])
        except ValueError:
            return False
        if ip.is_private or ip.is_loopback or ip.is_link_local or ip.is_reserved:
            return False
    return True


def load_remote_epub(url: str, book_id: str) -> dict:
    if not _is_safe_https(url):
        return {"error": "Blocked unsafe or non-HTTPS EPUB URL"}
    digest = hashlib.sha256(f"{book_id}:{url}".encode()).hexdigest()[:16]
    dest = cache_root() / f"book-{digest}.epub"
    if not dest.exists():
        req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
        with urllib.request.urlopen(req, timeout=20) as resp:
            data = resp.read(MAX_EPUB_BYTES + 1)
            if len(data) > MAX_EPUB_BYTES:
                return {"error": "EPUB file exceeds size limit"}
            dest.write_bytes(data)
    return _extract_epub(dest)


def main() -> None:
    if len(sys.argv) < 3:
        raise ValueError("Missing arguments")
    mode = sys.argv[1]
    if mode == "cbz":
        print(json.dumps(extract_cbz(sys.argv[2])))
    elif mode == "book-local":
        print(json.dumps(load_local_book(sys.argv[2])))
    elif mode == "book-url":
        bid = sys.argv[3] if len(sys.argv) >= 4 else "book"
        print(json.dumps(load_remote_epub(sys.argv[2], bid)))
    else:
        raise ValueError("Unknown mode")


if __name__ == "__main__":
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(1))
    try:
        main()
    except (OSError, ValueError) as exc:
        print(json.dumps({"error": str(exc)}))
        sys.exit(0)
