#!/usr/bin/env python3
"""Stands where ani-cli expects mpv and hands the episode to Media Corner. ani-cli only passes the audio, the subtitles
and the referrer to a player with "mpv" in its name, so this file has to keep it. When Media Corner is closed or cannot
take the address, the real mpv plays it with the same arguments."""
import json
import os
import re
import shutil
import subprocess
import sys

OPTIONS = {"--referrer": "referer", "--audio-file": "audio", "--sub-file": "sub", "--force-media-title": "title"}


def read_request(args: list) -> dict:
    request = {"url": "", "episode": "", "hls": "--demuxer-lavf-format=hls" in args}
    for arg in args:
        name, _, value = arg.partition("=")
        if name in OPTIONS:
            request[OPTIONS[name]] = value
        elif arg.startswith("--http-header-fields=Origin: "):
            request["origin"] = arg.split(": ", 1)[1]
        elif not arg.startswith("-"):
            request["url"] = arg
    episode = re.search(r" Episode (\d+(?:\.\d+)?)$", request.get("title", ""))
    if episode:
        request["episode"] = episode.group(1)
    return request


def hand_over(request: dict) -> bool:
    try:
        proc = subprocess.run(["inir", "media-corner", "play", json.dumps(request)], capture_output=True, text=True, timeout=10, check=False)
    except (OSError, subprocess.SubprocessError):
        return False
    return proc.returncode == 0 and proc.stdout.strip() == "true"


def main() -> None:
    args = sys.argv[1:]
    if hand_over(read_request(args)):
        return
    mpv = shutil.which("mpv")
    if not mpv:
        sys.exit("Media Corner could not take this episode, and mpv is not installed")
    os.execv(mpv, [mpv] + args)


if __name__ == "__main__":
    main()
