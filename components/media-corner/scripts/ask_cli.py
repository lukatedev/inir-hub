#!/usr/bin/env python3
"""Asks ani-cli or ani-cli-mx for one episode, with no terminal, and prints the stream, the titles to choose from, or an error.

Both programs reach other programs for their menus and for playing. Here they find this same file under the names rofi
and mpv, so the answers come from Media Corner and nothing opens a window."""
import json
import os
import re
import shutil
import signal
import subprocess
import sys
import tempfile

EXTRA = {"ani-cli": [], "ani-cli-mx": ["-t", "anime"]}
NAVIGATION = {"Buscar de nuevo", "Volver al inicio", "Salir"}
TIMEOUT = 120


def plain(title: str) -> str:
    return re.sub(r"[\W_]+", "", re.sub(r"\[[^\]]*\]", "", title)).casefold()


def answer_menu(prompt: str, lines: list, title: str, pick: str) -> tuple:
    """The line to choose, and the titles to show the person when that is for them to say."""
    lines = [line for line in lines if line.strip() and line.partition(" ")[2] not in NAVIGATION]
    if prompt.startswith("Selecciona fuente") and lines:
        return lines[0], []
    if not prompt.startswith(("Select anime", "Selecciona anime")):
        return "", []
    if pick in lines:
        return pick, []
    same = [line for line in lines if plain(re.sub(r"^\d+ ", "", line)) == plain(title)]
    return (same[0], []) if len(same) == 1 else ("", lines)


def read_stream(args: list) -> dict:
    options = dict(arg.split("=", 1) for arg in args if arg.startswith("--") and "=" in arg)
    origin = re.search(r"Origin: ?(https://[^\s,]+)", " ".join(args))
    return {
        "url": next((arg for arg in args if arg.startswith("http")), ""),
        "referer": options.get("--referrer", ""),
        "origin": origin.group(1) if origin else "",
        "audio": options.get("--audio-file", ""),
        "sub": options.get("--sub-file", ""),
        "hls": "--demuxer-lavf-format=hls" in args,
    }


def save(name: str, value) -> None:
    with open(os.path.join(os.environ["MEDIA_CORNER_ASK"], name), "w", encoding="utf-8") as out:
        json.dump(value, out)


def load(folder: str, name: str):
    try:
        with open(os.path.join(folder, name), encoding="utf-8") as saved:
            return json.load(saved)
    except OSError:
        return None


def as_rofi(args: list) -> None:
    prompt = args[args.index("-p") + 1] if "-p" in args else ""
    line, choices = answer_menu(prompt, sys.stdin.read().splitlines(), os.environ["MEDIA_CORNER_TITLE"], os.environ["MEDIA_CORNER_PICK"])
    if choices:
        save("choices", choices)
    if not line:
        sys.exit(1)
    print(line)


def as_mpv(args: list) -> None:
    if "--frames=1" not in args:
        save("stream", read_stream(args))
        return
    # ani-cli-mx tries each address with one frame before it settles on one.
    mine = os.environ["MEDIA_CORNER_ASK"]
    real = shutil.which("mpv", path=os.pathsep.join(p for p in os.environ["PATH"].split(os.pathsep) if p != mine))
    if not real:
        sys.exit(1)
    os.execv(real, [real] + args)


def ask(cli: str, title: str, episode: str, pick: str) -> dict:
    binary = shutil.which(cli) if cli in EXTRA else None
    query = re.sub(r"[\x00-\x1f]", " ", title).strip().lstrip("-")[:160]
    if not binary or not query or not re.fullmatch(r"\d+(\.\d+)?", episode):
        return {"error": f"{cli} cannot look for this"}
    with tempfile.TemporaryDirectory(prefix="media-corner-") as folder:
        for name in ("rofi", "mpv"):
            os.symlink(os.path.abspath(__file__), os.path.join(folder, name))
        env = dict(os.environ, PATH=folder + os.pathsep + os.environ["PATH"], ANI_CLI_PLAYER=os.path.join(folder, "mpv"),
                   MEDIA_CORNER_ASK=folder, MEDIA_CORNER_TITLE=title, MEDIA_CORNER_PICK=pick)
        proc = subprocess.Popen([binary, "--rofi", "--exit-after-play", "-e", episode] + EXTRA[cli] + [query], env=env, text=True,
                                stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE, start_new_session=True)
        try:
            errors = proc.communicate(timeout=TIMEOUT)[1]
        except subprocess.TimeoutExpired:
            return {"error": f"{cli} took too long to answer"}
        finally:
            try:
                os.killpg(proc.pid, signal.SIGTERM)
            except ProcessLookupError:
                pass
        stream, choices = load(folder, "stream"), load(folder, "choices")
    if stream and stream["url"]:
        return {"stream": stream}
    if choices:
        return {"choices": choices}
    said = re.findall(r"\x1b\[1;31m(.*?)\x1b\[0m", errors)
    return {"error": f"{cli}: {said[-1][:200]}" if said else f"{cli} found nothing"}


if __name__ == "__main__":
    name = os.path.basename(sys.argv[0])
    if name == "rofi":
        as_rofi(sys.argv[1:])
    elif name == "mpv":
        as_mpv(sys.argv[1:])
    else:
        signal.signal(signal.SIGTERM, lambda *_: sys.exit(1))
        print(json.dumps(ask(*sys.argv[1:5])))
