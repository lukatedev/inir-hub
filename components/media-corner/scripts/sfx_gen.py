#!/usr/bin/env python3
"""Generate subtle Netflix-style UI sound effects as tiny local WAV files using Python stdlib only."""
import json
import math
import os
from pathlib import Path
import signal
import struct
import sys
import wave

SAMPLE_RATE = 22050


def sfx_dir() -> Path:
    base = Path(os.environ.get("XDG_CACHE_HOME", str(Path.home() / ".cache")))
    target = base / "inir" / "media-corner-sfx"
    target.mkdir(parents=True, exist_ok=True)
    return target


def write_wav(path: Path, samples: list[float]) -> None:
    if path.exists() and path.stat().st_size > 44:
        return
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SAMPLE_RATE)
        frames = bytearray()
        for s in samples:
            v = max(-1.0, min(1.0, s))
            frames.extend(struct.pack("<h", int(v * 32767)))
        wf.writeframes(bytes(frames))


def synth_nav_tick() -> list[float]:
    # Warm soft cinema thump-tick (~55ms) inspired by Netflix TV card focus step
    n = int(SAMPLE_RATE * 0.055)
    out = []
    for i in range(n):
        t = i / SAMPLE_RATE
        env = math.exp(-t * 68.0) * min(1.0, t * 400.0)
        freq = 240.0 + 180.0 * math.exp(-t * 90.0)
        val = (math.sin(2.0 * math.pi * freq * t) * 0.55 + math.sin(2.0 * math.pi * freq * 2.0 * t) * 0.12) * env
        out.append(val * 0.42)
    return out


def synth_select() -> list[float]:
    # Smooth ascending glass chime (~110ms)
    n = int(SAMPLE_RATE * 0.11)
    out = []
    for i in range(n):
        t = i / SAMPLE_RATE
        env = math.exp(-t * 28.0) * min(1.0, t * 250.0)
        f1 = 360.0 + 220.0 * (1.0 - math.exp(-t * 35.0))
        val = (math.sin(2.0 * math.pi * f1 * t) * 0.5 + math.sin(2.0 * math.pi * (f1 * 1.5) * t) * 0.2) * env
        out.append(val * 0.36)
    return out


def synth_back() -> list[float]:
    # Gentle descending soft pulse (~80ms)
    n = int(SAMPLE_RATE * 0.08)
    out = []
    for i in range(n):
        t = i / SAMPLE_RATE
        env = math.exp(-t * 38.0) * min(1.0, t * 300.0)
        freq = 320.0 - 110.0 * (t / 0.08)
        out.append(math.sin(2.0 * math.pi * freq * t) * env * 0.32)
    return out


def main() -> None:
    root = sfx_dir()
    nav = root / "nav_tick.wav"
    sel = root / "select_chime.wav"
    back = root / "back_soft.wav"
    write_wav(nav, synth_nav_tick())
    write_wav(sel, synth_select())
    write_wav(back, synth_back())
    print(json.dumps({
        "nav": nav.as_uri(),
        "select": sel.as_uri(),
        "back": back.as_uri(),
    }))


if __name__ == "__main__":
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(1))
    try:
        main()
    except OSError as exc:
        print(json.dumps({"error": str(exc)}))
        sys.exit(0)
