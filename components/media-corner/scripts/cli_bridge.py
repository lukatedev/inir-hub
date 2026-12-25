#!/usr/bin/env python3
"""Optional CLI tool detection, safe stream URL resolution (yt-dlp/streamlink), and opt-in CLI launcher."""
import json
import os
import re
import shutil
import signal
import subprocess
import sys
from urllib.parse import urlparse

TOOLS = [
    "ani-cli",
    "ani-cli-mx",
    "mov-cli",
    "yt-dlp",
    "streamlink",
    "mpv",
    "vlc",
    "celluloid",
    "haruna",
]

PLAY_HERE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "play_here_mpv.py")
SAFE_HTTPS_RE = re.compile(r"^https://[^\s\"'<>`]+$", re.IGNORECASE)


def detect_tools() -> dict:
    return {name: shutil.which(name) is not None for name in TOOLS}


def is_safe_https(url: str) -> bool:
    if not url or len(url) > 4096 or not SAFE_HTTPS_RE.match(url):
        return False
    parsed = urlparse(url)
    host = (parsed.hostname or "").lower()
    if not host or host in ("localhost", "127.0.0.1", "::1") or host.endswith(".localhost"):
        return False
    return True


def resolve_stream(page_url: str, max_height: str = "auto") -> dict:
    if not is_safe_https(page_url):
        return {"error": "Only public HTTPS URLs can be resolved"}

    host = (urlparse(page_url).hostname or "").lower()
    if any(dom in host for dom in ("twitch.tv", "kick.com")) and shutil.which("streamlink"):
        quality = f"{max_height}p,best" if max_height in ("1080", "720", "480") else "best"
        try:
            proc = subprocess.run(
                ["streamlink", "--stream-url", page_url, quality],
                capture_output=True,
                text=True,
                timeout=18,
                check=False,
            )
            url = proc.stdout.strip().splitlines()[0] if proc.stdout.strip() else ""
            if proc.returncode == 0 and is_safe_https(url):
                return {"url": url, "extractor": "streamlink", "title": host}
        except (OSError, subprocess.SubprocessError):
            pass

    if shutil.which("yt-dlp"):
        cap = f"[height<={max_height}]" if max_height in ("1080", "720", "480") else ""
        fmt = f"best[ext=mp4]{cap}[vcodec!=none][acodec!=none]/best{cap}[vcodec!=none][acodec!=none]/best"
        try:
            proc = subprocess.run(
                ["yt-dlp", "--no-playlist", "--no-warnings", "-f", fmt, "-g", "--", page_url],
                capture_output=True,
                text=True,
                timeout=20,
                check=False,
            )
            lines = [ln.strip() for ln in proc.stdout.splitlines() if ln.strip()]
            if proc.returncode == 0 and lines and is_safe_https(lines[0]):
                return {"url": lines[0], "extractor": "yt-dlp", "title": host}
            err = proc.stderr.strip().splitlines()[-1] if proc.stderr.strip() else "yt-dlp could not extract a direct stream"
            return {"error": err[:220]}
        except subprocess.TimeoutExpired:
            return {"error": "Stream resolution timed out"}
        except OSError as exc:
            return {"error": str(exc)}

    return {"error": "Install yt-dlp (or streamlink for Twitch/Kick) to play platform streams inside Media Corner"}


def resolve_preview(trailer_id: str, title_query: str) -> dict:
    if not shutil.which("yt-dlp"):
        return {"error": "yt-dlp not installed"}

    clean_id = re.sub(r"[^a-zA-Z0-9_-]", "", str(trailer_id or ""))
    if 6 <= len(clean_id) <= 20:
        target = f"https://www.youtube.com/watch?v={clean_id}"
    else:
        clean_q = re.sub(r"[\x00-\x1f\"'`]", " ", str(title_query or "")).strip()[:100]
        if not clean_q:
            return {"error": "Empty preview query"}
        target = f"ytsearch1:{clean_q} official trailer"

    try:
        proc = subprocess.run(
            [
                "yt-dlp",
                "--no-playlist",
                "--no-warnings",
                "-f",
                "18/best[ext=mp4][height<=480][vcodec!=none][acodec!=none]/best[height<=480]/best",
                "-g",
                "--",
                target,
            ],
            capture_output=True,
            text=True,
            timeout=16,
            check=False,
        )
        lines = [ln.strip() for ln in proc.stdout.splitlines() if ln.strip()]
        if proc.returncode == 0 and lines and is_safe_https(lines[0]):
            return {"url": lines[0], "extractor": "yt-dlp"}
        return {"error": "No preview stream found"}
    except (OSError, subprocess.SubprocessError) as exc:
        return {"error": str(exc)}


def launch_optional_cli(cli_id: str, query: str, player: str) -> dict:
    allowed_clis = {"ani-cli", "ani-cli-mx", "mov-cli"}
    if cli_id not in allowed_clis:
        return {"error": "Unsupported CLI provider"}
    binary = shutil.which(cli_id)
    if not binary:
        return {"error": f"{cli_id} is not installed on this system"}

    clean_query = re.sub(r"[\x00-\x1f]", " ", str(query or "")).strip()[:160]
    if not clean_query:
        return {"error": "Title query is empty"}

    chosen_player = "vlc" if player == "vlc" and shutil.which("vlc") else "mpv"
    if cli_id in ("ani-cli", "ani-cli-mx"):
        cmd = [binary]
        if chosen_player == "vlc":
            cmd.append("--vlc")
        elif player in ("builtin", "mpv") and " " not in PLAY_HERE:  # ani-cli splits the player's name on spaces
            cmd = ["env", "ANI_CLI_PLAYER=" + PLAY_HERE, binary]
        cmd.append(clean_query)
    else:
        cmd = [binary, "--player", chosen_player, "--", clean_query]

    # Launch detached in a terminal if available, since community CLIs are interactive pickers
    term = None
    for candidate in ("foot", "kitty", "alacritty", "wezterm", "ghostty", "konsole", "gnome-terminal", "xterm"):
        path = shutil.which(candidate)
        if path:
            term = (candidate, path)
            break

    if term:
        name, path = term
        if name == "wezterm":
            full_cmd = [path, "start", "--"] + cmd
        elif name in ("gnome-terminal",):
            full_cmd = [path, "--"] + cmd
        else:
            full_cmd = [path, "-e"] + cmd
    else:
        full_cmd = cmd

    try:
        subprocess.Popen(full_cmd, stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
        return {"ok": True, "launched": cli_id}
    except OSError as exc:
        return {"error": str(exc)}


def main() -> None:
    if len(sys.argv) < 2:
        raise ValueError("Missing command")
    action = sys.argv[1]
    if action == "detect":
        print(json.dumps(detect_tools()))
        return
    if action == "resolve" and len(sys.argv) >= 3:
        cap = sys.argv[3] if len(sys.argv) >= 4 else "auto"
        print(json.dumps(resolve_stream(sys.argv[2], cap)))
        return
    if action == "preview":
        tid = sys.argv[2] if len(sys.argv) >= 3 else ""
        tquery = sys.argv[3] if len(sys.argv) >= 4 else ""
        print(json.dumps(resolve_preview(tid, tquery)))
        return
    if action == "launch" and len(sys.argv) >= 4:
        player = sys.argv[4] if len(sys.argv) >= 5 else "mpv"
        res = launch_optional_cli(sys.argv[2], sys.argv[3], player)
        if "error" in res:
            print(res["error"], file=sys.stderr)
            sys.exit(1)
        print(json.dumps(res))
        return
    raise ValueError("Unknown action")


if __name__ == "__main__":
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(1))
    try:
        main()
    except (OSError, ValueError) as exc:
        print("Media Corner CLI bridge: " + str(exc), file=sys.stderr)
        sys.exit(1)
