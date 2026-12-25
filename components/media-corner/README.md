# Media Corner

A standalone, multi-family cinema streaming, live video, manga and book application for iNiR, inspired by Apple TV+ and Netflix. Works across Material, iRiS, and Waffle with its own curated themes, customizable layouts, multiple profiles, on-device recommendations, built-in video player, and manga/book readers.

## Open It

- **App launcher:** Click **Media Corner** in Material, iRiS, or Waffle.
- **Niri / Umbriel keybind:** `Mod+Shift+M { spawn "inir" "media-corner" "toggle"; }`

## Highlights

- **Bespoke Apple TV+ & Netflix Aesthetics:** Choose from 5 independent cinema themes (*Apple TV Obsidian*, *Netflix Cinema*, *Apple Studio Light*, *Midnight Sapphire*, *Warm Theatre*), 3 layouts (*Apple TV+ Floating Pill*, *Netflix Cinema Header*, *Editorial Glass Sidebar*), customizable grid density (*Compact*, *Comfortable*, *Cinema*), hero banner size, and card aspect ratios.
- **Multi-Profile & On-Device Recommendation Algorithm:** Create up to 10 profiles (including Kids profiles that filter mature genres). Each profile keeps its own watchlist, watch/reading progress, likes/dislikes, channel subscriptions, and a local weighted taste vector that computes Match % badges and personalized *Top Picks* and *Because you watched…* rows with zero telemetry.
- **Built-in Video Player + External Players:** Watch inside Media Corner's built-in `QtMultimedia` player (play/pause, seek bar with buffer preview, ±10s skip, volume/mute, 0.5x–2x speed, aspect crop toggle, embedded audio/subtitle tracks, external SRT/VTT subtitle renderer with delay offset, keyboard shortcuts) or hand off seamlessly to **mpv** (with live Unix-socket IPC control bar), **VLC**, **Celluloid**, or **Haruna**.
- **User-Managed Sources (Zero Unofficial Defaults):** Media Corner ships only official open metadata catalogs (AniList, Cinemeta, MangaDex, Gutendex/Project Gutenberg). In **Sources**, opt in to add:
  - **Stremio Add-ons** (HTTPS `manifest.json` with capability inspection before saving)
  - **Optional Local CLIs** (`ani-cli`, `ani-cli-mx`, `mov-cli` when installed by you)
  - **OPDS 1.2/2.0 Feeds** (Komga, Kavita, Calibre-Web, Standard Ebooks)
  - **Suwayomi-Server (Tachidesk)** to read your Mihon/Tachiyomi extension libraries
  - **RSS / Atom Feeds**, **JSON Catalog APIs**, **Web Search (`%s`)**, and **Local Folders** (`.mp4`, `.mkv`, `.cbz`, `.epub`, `.txt`, `.md`)
- **Live & Video Platforms (Lightweight, No Browser Engine):** Follow YouTube channels via zero-key official RSS (or add your own YouTube Data API v3 key), Twitch channels (Helix API), and Kick channels per profile. Paste any YouTube, Twitch, or Kick URL to play via `yt-dlp` or `streamlink` directly in Media Corner, `mpv`, or `VLC`.
- **Built-in Manga & Book Readers:** Read MangaDex chapters, Suwayomi libraries, and local `.cbz` archives in **Vertical Webtoon**, **LTR**, or **RTL** modes with zoom; read Project Gutenberg EPUBs, OPDS books, and local `.epub`/`.txt`/`.md` files in an Apple Books-style reader with Paper/Sepia/Dark themes, font scaling, and Table of Contents.

## IPC

| Command | Action |
|---|---|
| `inir media-corner toggle` · `open` · `close` | Show or hide Media Corner |
| `inir media-corner search "<query>"` | Search across movies, series, anime, manga, books, and custom sources |
| `inir media-corner go <section>` | Open `home`, `movies`, `anime`, `live`, `manga`, `books`, `mylist`, `sources`, or `customize` |
| `inir media-corner profile "<name>"` | Switch active profile and open |
| `inir media-corner togglePause` · `seek <sec>` · `stop` | Control active video playback |

## Security & Files

- **Options:** `~/.config/inir/plugins/media-corner.json`
- **Private API keys & tokens:** `~/.config/inir/plugins/media-corner-secrets.json` (written atomically with `0600` permissions via stdin; never stored in the repo)
- **Profiles, watchlists & progress:** `~/.local/state/inir/media-corner-profiles.json`
- **Reader cache (CBZ/EPUB):** `~/.cache/inir/media-corner-reader/`
- Strict HTTPS & anti-SSRF IP validation on external streams and feeds; LAN access requires explicit opt-in per self-hosted source. Nothing runs while Media Corner is closed.
