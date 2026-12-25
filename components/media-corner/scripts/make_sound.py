#!/usr/bin/env python3
"""Render the opening sound of Media Corner once, into the cache, and print where it is.

A projector switch, then a low fifth that opens upwards like the beam. Made here, so it is nobody else's sound.
"""
import array
import math
import os
from pathlib import Path
import random
import sys
import wave

RATE = 32000
LENGTH = 2.1


def render() -> array.array:
    noise = random.Random(7)
    voices = [(65.41, 0.30, 0.34), (98.0, 0.22, 0.40), (196.0, 0.13, 0.52), (293.66, 0.09, 0.66), (587.33, 0.035, 0.78)]
    samples = array.array("h")
    for i in range(int(RATE * LENGTH)):
        t = i / RATE
        value = 0.0
        if t < 0.03:
            value += noise.uniform(-0.5, 0.5) * math.exp(-t * 190)
        for freq, level, start in voices:
            if t > start:
                dt = t - start
                envelope = min(1.0, dt / 0.09) * math.exp(-dt * 2.3)
                value += level * envelope * (math.sin(2 * math.pi * freq * t) + 0.3 * math.sin(4 * math.pi * freq * 1.002 * t))
        value *= min(1.0, (LENGTH - t) / 0.25)
        samples.append(int(max(-1.0, min(1.0, value)) * 30000))
    return samples


def main() -> None:
    cache = Path(os.environ.get("XDG_CACHE_HOME") or Path.home() / ".cache")
    target = cache / "media-corner-opening.wav"
    if not target.exists():
        cache.mkdir(parents=True, exist_ok=True)
        tmp = target.with_name("media-corner-opening.tmp")
        with wave.open(str(tmp), "wb") as out:
            out.setnchannels(1)
            out.setsampwidth(2)
            out.setframerate(RATE)
            out.writeframes(render().tobytes())
        os.replace(tmp, target)
    print(target)


if __name__ == "__main__":
    try:
        main()
    except OSError as exc:
        print("Could not write the opening sound: " + str(exc), file=sys.stderr)
        sys.exit(1)
