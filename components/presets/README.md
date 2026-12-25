# Presets

Save the look of your desktop as presets and put one on again with a click. A window opened from the app launcher in every family (Material, iRiS, Waffle, NiHiL).

- **The gallery** draws each preset with its own wallpaper, colours, font and bar, in folders, with the pinned ones first and a mark on the one that is on now.
- **What to apply** lists the groups of the chosen preset (shell family, bar, theme, typography, icons, wallpaper, dock, surfaces, panels) with how many settings each would change. Open a group to read them, from and to; untick it to leave that part of your desktop alone. **Change the wallpaper picture too** keeps your picture when it is off.
- **Apply** changes only what the preset saved. **Undo last apply** goes back, and **Undo history** goes back to any look iNiR saved before a change.
- **Warnings** say when a preset names a wallpaper that is gone, a font that is not installed or a family you do not have.
- **Day and night** puts one preset on by day and another by night, at the hours you set. It is off until you turn it on.
- **Quick edit** changes the settings inside a preset with switches, sliders, choices, colours and fonts. **Remove** leaves a setting as you have it when the preset is applied.
- **Import** takes one or more `.look.json` files, picked or dropped on the window. **Export** writes one; **It is for someone else** leaves out what names files in your home folder.
- **Update from current look**, **Edit saved groups**, **Rename**, **Duplicate**, **Move to a folder**, and a **Trash** that restores.

Full guide: `docs/presets/PRESETS.md`.

## NiHiL

iNiR's look files do not hold NiHiL's own settings. A preset saved on NiHiL brings back the family, theme, wallpaper, typography and the rest, but not those. The window says so where it matters.

## Keyboard

| Key | What it does |
| --- | --- |
| Arrows, Home, End | Move through the gallery |
| Enter | Apply the chosen preset |
| Space | Show the chosen preset (in a narrow window) |
| Delete | Move it to the trash, after asking |
| F2 | Rename it |
| Ctrl+F | Search |
| Tab, Shift+Tab | Every other control |
| Escape | Close the menu or sheet, clear the search, then close the window |

## IPC

```
inir presets toggle | open | close
inir presets apply <name>
inir presets next | previous | random
inir presets undo
inir presets list
```

`apply`, `next`, `previous`, `random` and `undo` work without opening the window and answer with a notification when it is closed. The case of the name does not matter. `next`, `previous` and `random` choose from the folder chosen in the window (every folder when it shows All presets). `list` prints the names Presets last read, one per line.

Keybinds for Niri or Umbriel:

```kdl
Mod+Shift+P { spawn "inir" "presets" "toggle"; }
Mod+Shift+N { spawn "inir" "presets" "next"; }
```

## Files and options

- A preset is `<name>.look.json` in `~/.local/share/inir-presets` (folders one level deep), or in the folder chosen in **Presets folder**.
- Options are in `~/.config/inir/plugins/presets.json`: `root`, `lastFolder`, `applyWallpaper`, `dayNight`, `dayPreset`, `nightPreset`, `dayStart`, `nightStart`. The names for `list` and the preset applied last are in `presets-index.json` in the shell's state folder.
- Presets never writes iNiR's settings: every change to the desktop is made by `inir look import` or `inir look restore`.
- Nothing runs while the window is closed, except the clock of Day and night (once a minute) while you have it on.

## Permissions

`files`: reads and writes the presets folder, reads the look files you import and writes the ones you export. `process`: runs `inir look export|import|history|restore`; mkdir, mv, rm, find and test on the presets folder; notify-send for the answers of the IPC calls; and xdg-open for **Open presets folder**. No network.

## Tests

```
node tests/test_preset_logic.js
node tests/test_store_logic.js
node tests/test_schedule_logic.js
node tests/test_quick_catalog.js
node tests/test_history_logic.js
qmltestrunner -platform offscreen -input tests/tst_presets.qml
```
