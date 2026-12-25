# Media Corner

Films, series, anime, manga, books and live channels in one place that looks like a cinema. It opens in a window, or
over the whole screen of a TV, where the arrow keys, Enter and Escape reach everything.

## Open it

- App launcher: **Media Corner**.
- Niri keybind: `Mod+Shift+M { spawn "inir" "media-corner" "toggle"; }`
- On the TV: `inir media-corner tv`, or press **F** inside it.

The first time, a short opening plays. Any key skips it, and Settings turns it or its sound off.

## Places

| Place | What it has |
|---|---|
| Home | The title of the moment with its trailer, what you left half way, the Top 10 films, moods, and rows picked from what you watch |
| Films, Series, Anime | A whole catalogue by genre, on now, most seen or best rated |
| Read | Manga from MangaDex and books from Project Gutenberg, plus your own CBZ and EPUB files |
| Channels | The YouTube, Twitch and Kick channels you follow |
| New and Top 10 | The ten films people are watching, films just out and series that start this year |
| Calendar | The episodes of the week, day by day, all of them or only yours |
| Surprise me | Say what mood you are in, and it picks a title you have not seen |
| My corner | Your list, what you left half way, your history and the real time you have watched here |

Rest on a card and it grows with the trailer, without sound. Open it and the poster becomes the title's page.

## What you need

Browsing and reading need nothing. For the rest, install what you want to use; **Settings › Programs** shows which
ones it found.

| Program | For |
|---|---|
| `yt-dlp` | Trailers, and YouTube, Twitch and Kick |
| `mpv` | What the window cannot play. Media Corner keeps its controls and saves where you were |
| `streamlink` | Another way into live channels |

## Sources

Media Corner ships with no sources for films and series, and nobody has reviewed the ones you add: you decide what to
trust, and checking the rights to what a source offers is up to you. Add them in **Settings › Sources**:

- **Stremio add-on**: the address of its `manifest.json`. You see what it sends before you add it.
- **Folder**: your own films, comics and books.
- **Web search**: an address with `%s` where the title goes. It opens in your browser.
- **RSS**, **OPDS**, **Suwayomi** and **JSON catalogue**: podcasts, libraries and servers of your own.

**Settings › Programs** can also turn on ani-cli and mov-cli. Media Corner neither brings nor installs them: they show
up only if you installed them yourself, they start turned off, and using them is your responsibility. Both search in a terminal, with their own menus.

**ani-cli** hands the episode you choose to Media Corner, which plays it in its own window, with its controls, and remembers where you were. That window's player cannot send the headers some addresses ask for, nor join a separate audio track: those open in mpv, by themselves, still linked to Media Corner. It needs Media Corner open and "This window" or mpv as the default player, and works with ani-cli-mx if it reads `ANI_CLI_PLAYER` as ani-cli does. If you close Media Corner first, mpv plays it on its own. The next episode is chosen in the terminal.

**mov-cli** opens in mpv or VLC, not in Media Corner. It finds nothing until it has a plugin and a default scraper:

- The `mov-cli-test` plugin only has free and Creative Commons films. Other plugins are your choice.
- On Arch that plugin also needs `python-aiohttp` and `python-nodejs-wheel` (AUR). Without them it does not load.
- "You must choose a scraper" means none is set. In `~/.config/mov-cli/config.toml`, under `[mov-cli.scrapers]`, write `default = "test"`.
- To see an error whole, run it yourself: `mov-cli -- "Sita Sings the Blues"`.

## Options

| Settings | What it holds |
|---|---|
| Playing | Player, quality, subtitles (language, size, dark plate), next episode, graphics card decoding |
| Sources | Your sources: add, turn off, reorder, remove |
| Programs | What is installed, and the programs of the community |
| Reading | Manga page by page or in one strip, its language, the page colour and size of book text |
| Opening and motion | TV mode, the opening and its sound, trailers by themselves, less motion |
| People | Profiles, one for children, and whether to ask who is watching |
| Keys | Your own keys for YouTube, Twitch and OpenSubtitles. None is required |

## Keys

| Where | Key | Does |
|---|---|---|
| Anywhere | Arrows, Enter | Move and open |
| | Escape, Backspace | Back; at the front page Escape closes it |
| | F or F11 | TV mode |
| | / | Search |
| | M | Trailer sound |
| Player | Space or K | Pause and go on |
| | Left, Right or J, L | 10 seconds back or on |
| | Up, Down or +, - | Volume (in TV mode up and down reach the buttons) |
| | S · N · C · M | Skip 85 s · next episode · fill the screen · mute |
| Reader | Arrows, Space | Turn or scroll the page |
| | N · P | Next and previous chapter |

## IPC

| Call | Does |
|---|---|
| `inir media-corner toggle` · `open` · `close` | Shows or hides it |
| `inir media-corner tv` | Opens it over the whole screen |
| `inir media-corner search "<text>"` | Searches |
| `inir media-corner go <place>` | `home`, `movies`, `series`, `anime`, `read`, `live`, `new`, `week`, `surprise`, `mine`, `settings` |
| `inir media-corner pause` · `resume` · `togglePause` · `stop` | Controls what is playing |
| `inir media-corner seek <seconds>` | Jumps to a point |
| `inir media-corner play <json>` | Plays what ani-cli found. Its button uses it, you do not need to |

## Files

- Options and sources: `~/.config/inir/plugins/media-corner.json`. Your keys: `media-corner-secrets.json` beside it,
  readable only by you.
- Profiles, lists and progress: `media-corner-profiles.json` in iNiR's state folder.
- Cache: the opening's sound (`~/.cache/media-corner-opening.wav`) and manga covers (`~/.cache/inir/media-corner-covers`).

Coming from 1.x, your sources, list and progress move over the first time you open it. The old files stay where they
were. Nothing runs while it is closed.
