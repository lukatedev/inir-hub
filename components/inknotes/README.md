# Ink Notes

Markdown notes in plain files, with folders, search, pins and a trash. A window opened from the app launcher in Material, iRiS and Waffle.

- Notes are `.md` files in `Documents/inknotes` (or a hidden app folder, or any absolute folder, chosen in Settings). Folders are one level deep.
- A rich editor that writes Markdown: headings, bullets, numbers, checklists, code blocks, quotes, horizontal rules, bold, italic, strikethrough, inline code, links, undo and redo, zoom, and a plain Markdown view.
- Copy the open note as Markdown (Ctrl+Shift+C, or the More menu in the editor header) or export a copy as a `.md` file to a path you type.
- Search finds titles and text; a note found by its text shows a snippet around the match and how many times it appears.
- The notes list works from the keyboard: Up and Down move, Enter opens, F2 renames, Delete moves to the trash.
- Trash in `.trash` inside the notes folder, kept 7, 30 or 90 days, or never purged. Purging happens only when the window opens.
- Options (location, sort, trash days, pins, last note, per-note font and size, zoom, pane and toolbar visibility) are in Ink Notes' own plugin file.

Full guide and shortcuts: `docs/inknotes/INKNOTES.md`.

## IPC

```
inir inknotes toggle
inir inknotes open
inir inknotes close
inir inknotes newNote
```

Keybind for Niri or Umbriel:

```kdl
Mod+Shift+N { spawn "inir" "inknotes" "toggle"; }
```

## Permissions

`files`: reads and writes the notes folder, and writes an exported copy where you ask. `process`: runs mkdir, mv, rm, find, grep and test on it, and xdg-open for "Open notes folder". Copy uses the shell's clipboard. No network.

## Tests

```
node tests/test_md_ops.js
node tests/test_notes_logic.js
/usr/lib/qt6/bin/qmltestrunner -platform offscreen -input tests/tst_editor.qml
/usr/lib/qt6/bin/qmltestrunner -platform offscreen -input tests/tst_markdown.qml
```
