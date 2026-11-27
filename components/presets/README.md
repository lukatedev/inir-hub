# Presets

Save the look of your desktop as named presets, keep them in folders, and apply one with a click. A window opened from the app launcher in Material, iRiS and Waffle.

- **Save current look** exports the look iNiR has now and keeps the groups you choose: shell family, bar, theme, typography, icons, wallpaper, dock, surfaces, panels. A group the current look does not have cannot be chosen.
- **Apply** lays the preset over your current look and imports the result with `inir look import`, so only what the preset saved changes. **Groups to apply** lets you untick groups for this apply (all are ticked each time you choose a preset); **Also apply the wallpaper** turns the wallpaper off for that apply. **Preview changes** shows what an apply of the ticked groups would change (a dry run).
- **Undo last apply** goes back to the look iNiR saved right before it. **Undo history** (folders pane) lists every look iNiR saved before an apply, import or restore, with when and why, and goes back to any of them (`inir look history --json`, `inir look restore N`).
- **Quick edit** shows the settings inside a preset like a Settings page: about 70 named settings by section (theme and colours, style, typography, bar, dock, surfaces, panels, wallpaper) with switches, sliders, choices, colour swatches and font fields; every other setting under **More settings** with a readable name; lists show how many items they hold. Search by name. **Remove** leaves a setting as you have it when the preset is applied; **Kept as you have it** lists those and **Bring back** takes the value from your current look on save. **Revert** undoes a change before saving.
- **Update from current look**, **Edit saved groups**, **Rename**, **Duplicate** ("<name> (copy)"), **Move**, **Delete** (to the trash). **Import a look file** (the icon beside Save current look) turns a `.look.json` you type the path of into a preset.
- **Trash** lists what was moved there, restores any entry, and empties it for good (only the entries Presets made).
- Presets are files, `<name>.look.json`, in `~/.local/share/inir-presets` (folders one level deep) or the folder chosen in **Presets folder**, which is checked before use; a folder in the options file that cannot be used is reported, not replaced quietly.
- Options (`root`, `lastFolder`, `applyWallpaper`) are in Presets' own plugin file, `~/.config/inir/plugins/presets.json`. The names for `list` and the preset applied last (for `next`) are kept in `presets-index.json` in the shell's state folder.
- Presets never write iNiR's settings themselves: every change to the desktop is made by `inir look import` or `inir look restore`.

Full guide: `docs/presets/PRESETS.md`.

## Keyboard

Up and Down move through the list, Enter applies the chosen preset, Delete moves it to the trash (after asking), F2 renames it, Ctrl+F searches. Escape clears the search, closes a sheet, then closes the window.

## IPC

```
inir presets toggle
inir presets open
inir presets close
inir presets apply <name>
inir presets next
inir presets random
inir presets list
```

`apply` opens the window and applies the preset with that name (case does not matter). `next` applies the preset after the one applied last, in name order, and `random` a random one other than the last; both choose from the folder chosen in the window (every folder when it shows All presets) and open the window to do it. `list` prints the names the window read the last time it was open, one per line.

Keybind for Niri or Umbriel:

```kdl
Mod+Shift+P { spawn "inir" "presets" "toggle"; }
```

## Permissions

`files`: reads and writes the presets folder, and reads a look file you import. `process`: runs `inir look export|import|history|restore`, and mkdir, mv, rm, find and test on the presets folder, and xdg-open for "Open presets folder". No network.

## Tests

```
node tests/test_preset_logic.js
node tests/test_store_logic.js
node tests/test_quick_catalog.js
node tests/test_history_logic.js
```
