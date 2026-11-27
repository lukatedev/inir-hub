# Ink Notes

Open **Ink Notes** from the app launcher in Material, iRiS or Waffle. It opens a window with three panes: folders, the list of notes, and the editor.

## Notes and folders

Every note is a plain Markdown file (`.md`). Folders are real folders, one level deep. By default they live in `Documents/inknotes`. **Settings** can move the location to a hidden app folder or to any absolute folder; changing it does not move existing notes.

**New note** creates an empty note in the folder you are viewing and puts the cursor in it. Click the title to rename the note. Right-click a note to pin it, rename it, move it to another folder or move it to the trash. Right-click a folder to rename it or move it to the trash. Search looks in titles and in the text of every note; a note found by its text shows a snippet around the first match and how many times the words appear.

The list works from the keyboard: Up and Down move a cursor over the notes (it starts at the open note), Enter opens the note under it and puts the cursor in the editor, F2 renames it and Delete moves it to the trash.

The folder and list panes can be hidden with their buttons in the editor header (Ctrl+\\ and Ctrl+Shift+\\); the editor then takes the whole window. In a narrow window one pane shows at a time, with a back button.

## Editing

The editor shows formatted text and saves Markdown. Typing `# `, `## `, `### `, `- `, `* `, `1. ` or `[] ` at the start of a line starts a heading, list or checklist; three backticks and Enter start a code block. Enter after a heading gives body text, and Enter on an empty list item leaves the list. Click a checklist box to tick it. The format bar also has a quote and a horizontal rule, which goes after the current paragraph.

**More** in the editor header copies the note as Markdown to the clipboard, or exports a copy: type a path (`~/` is your home folder; `.md` is added when missing) and Ink Notes writes the note there. It never overwrites an existing file.

What you type is what the file holds: Markdown characters typed as text (`#tag`, `<`, `\`) stay plain text, and HTML in a note written elsewhere shows as text and is kept as it was. A line that starts with a mark typed as text, such as a pasted `### 1`, becomes that block when you pick a heading or list for it.

| Keys | Action |
| --- | --- |
| Ctrl+B, Ctrl+I, Ctrl+Shift+X | Bold, italic, strikethrough |
| Ctrl+E, Ctrl+K | Inline code, link |
| Ctrl+0 to Ctrl+3 | Body, heading 1 to 3 |
| Ctrl+Shift+7, 8, 9 | Numbers, bullets, checklist |
| Ctrl+Z, Ctrl+Shift+Z | Undo, redo |
| Ctrl+Shift+M | Show the Markdown text |
| Ctrl+=, Ctrl+-, Ctrl+wheel | Zoom from 80 % to 200 % |
| Ctrl+Shift+T | Hide or show the format bar |
| Ctrl+Shift+C | Copy the note as Markdown |
| Ctrl+N, Ctrl+F | New note, search |
| Up, Down, Enter | Move in the notes list, open the note (not while typing) |
| F2 | Rename the note under the list's cursor, or the open note |
| Delete | Move the note under the list's cursor, or the open note, to the trash (not while typing) |
| Escape | Clear the search; then leave the field; then close the window |

Each note remembers its own font (default, serif, mono) and size. Notes save a moment after you stop typing, when you switch notes and when the window closes. If the file changed outside Ink Notes since you opened it, nothing is written: Ink Notes asks whether to keep your version (written over the file) or reload the file. Until you answer, the note says "Changed on disk, not saved"; Escape or picking another note asks again.

## Trash

Deleted notes and folders go to `.trash` inside the notes folder, and their pins and fonts are forgotten: a restored note comes back unpinned, in the default font. **Trash** lists them with **Restore** and **Delete forever**, and **Empty trash** deletes everything after a confirmation. Items older than the days chosen in Settings (7, 30, 90 or never) are removed when the window opens; nothing runs while it is closed. Ink Notes keeps each deletion in a folder named by its time; anything else in `.trash` (a folder you chose that already had one) is never listed or deleted.

## Settings

Notes location (documents, hidden app folder or another folder) and sort order (last edited or title) as segmented choices, days to keep trashed notes, and a button that opens the notes folder in your file manager. Options are kept in Ink Notes' own plugin file.
