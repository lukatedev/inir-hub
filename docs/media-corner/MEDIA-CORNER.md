# Media Corner

Media Corner is a standalone, Apple TV+ and Netflix-inspired media application for every iNiR family (Material, iRiS, and Waffle). Open it from your app launcher or bind `inir media-corner toggle`.

## Features

- **Multi-Profile Streaming Shell:** Create separate profiles (including Kids mode) with independent watchlists, watch and reading history, channel follows, and an on-device recommendation algorithm that calculates Match % scores and personalized rows locally.
- **Customizable Themes & Layouts:** Switch between 5 independent cinema themes, Apple TV+ floating pill nav, Netflix cinema header, or Editorial glass sidebar, plus adjustable grid density, hero banner size, and poster/widescreen aspect ratios.
- **Built-in & External Video Players:** Play directly inside Media Corner's built-in `QtMultimedia` player (seek bar, ±10s skip, speed 0.5x–2x, volume, audio/subtitle tracks, SRT/VTT overlay with delay sync, aspect toggle) or hand off to `mpv` (with live IPC bar), `VLC`, `Celluloid`, or `Haruna`.
- **Modular User Sources:** Connect Stremio add-ons (`manifest.json`), optional user-installed CLIs (`ani-cli`, `ani-cli-mx`, `mov-cli`), OPDS feeds (Komga, Kavita, Calibre-Web), Suwayomi-Server (Mihon/Tachiyomi), RSS/Atom feeds, JSON catalogs, web searches, and local media folders.
- **Lightweight Live & Video Platforms:** Follow YouTube (zero-key RSS or optional Data API v3), Twitch (Helix API), and Kick channels per profile and stream with `yt-dlp` / `streamlink` without a browser engine.
- **Built-in Manga & Book Readers:** Read MangaDex, Suwayomi, and local `.cbz` files (Webtoon, LTR, RTL) plus Project Gutenberg, OPDS, and local `.epub`/`.txt`/`.md` books.

## Keybind Example

```kdl
Mod+Shift+M { spawn "inir" "media-corner" "toggle"; }
```
