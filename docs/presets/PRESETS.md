# Presets

Open **Presets** from the app launcher in any family. The window has three panes: folders, the gallery of presets, and the chosen preset. In a narrow window, or with large text, one pane shows at a time with a back button.

## Save a look

**Save current look** reads the look iNiR has now. Give it a name, pick a folder, and tick the groups to keep:

| Group | What it holds |
| --- | --- |
| Shell family | Which family is worn |
| Bar | The bar of each family |
| Theme | Theme, palette, custom theme, wallpaper theming |
| Typography | Fonts |
| Icons | iRiS icon set |
| Wallpaper | The wallpaper |
| Dock | The dock of each family |
| Surfaces | Widgets, surround, settings look, Waffle theming and background |
| Panels | Sidebars, notifications, control center, lock, task view |

A group the current look does not have is greyed out. A name that is already used in the folder gets a number.

iNiR's look files do not hold NiHiL's own settings. A preset saved on NiHiL keeps the family, theme, wallpaper, typography and the rest, but not those.

## The gallery

Each preset is drawn from what it holds: its wallpaper, its colours, its font and where its bar sits. The one that matches your desktop says **On now**. The pin puts a preset first in the list.

## Apply

Choose a preset. **What to apply** lists its groups and how many settings each would change on your desktop now. Open a group to read each setting, from the value you have to the value it would get; untick a group to leave that part alone for this apply. **Change the wallpaper picture too** keeps your picture when it is off.

Press **Apply** (or Enter). Only what the preset saved changes. **Undo last apply** (also **Undo** in the message at the bottom) brings back the look from before it.

A preset says so when its wallpaper is gone, a font it names is not installed, or its family is not installed. It can still be applied.

## Undo history

**Undo history** lists the looks iNiR saved before an apply, an import or a restore, newest first, with when and why, the family and the wallpaper. **Go back** (press it twice to confirm) restores that look. Going back saves the look you have now first, so it can be undone too.

## Day and night

Turn on **Change the look by itself**, set when the day and the night start, and choose a preset for each. Saving puts on the preset for this hour. A look you choose by hand stays until the next change. If a chosen preset is renamed or moved in Presets, Day and night follows it; if it is gone, a notification says so.

It is off until you turn it on. While it is on, Presets looks at the clock once a minute; while it is off, nothing runs with the window closed.

## Change a preset

- **Update from current look**: pick the groups to read again from the current look; the others stay as saved.
- **Quick edit**: the preset as a Settings page. Named settings are grouped by section (Theme and colours, Style, Typography, Bar, Dock, Surfaces, Panels, Wallpaper), each with the control it needs: a switch, a slider with its unit, a row of choices or a menu, a colour swatch with its hex code, a font field that suggests installed fonts. A named setting the preset does not hold yet shows at its default, marked **Default**, for the preset's family and groups. **More settings** (folded) holds every other setting in the preset with a name made from it, such as "Dock › Icon size"; lists show how many items they hold. Search by name. **Remove** a setting so applying the preset leaves it as you have it; any other setting a saved group lacks goes back to its default, as look files hold only what differs from the defaults. **Kept as you have it** lists the removed ones; **Bring back** takes that setting's value from your current look when you save. **Revert** undoes a change; a value that is not valid blocks **Save**. Name, groups, family and wallpaper stay.
- **Duplicate** saves a copy named "<name> (copy)" in the same folder.
- **Edit saved groups**: untick a group to remove it from the preset.
- **Rename**, **Move to a folder**, **Move to trash**. A name that a preset file in that folder already has, even one that cannot be read, is refused with a message, and nothing is overwritten.

The three dots beside a folder (or a right click) rename it or move it to the trash. In a narrow window one pane shows at a time, with a back button.


## Import and export

**Import** opens a file picker for one or more `.look.json` files, such as those exported with `inir look export` or shared by someone. Files can also be dropped on the window. Each becomes a preset in the folder you are in, with the groups it holds; nothing on your desktop changes until you apply it. A file that cannot be read is named in the message, and the others are still imported.

**Export**, under the three dots of a preset, writes a copy to a folder. **It is for someone else** leaves out the settings that name files in your home folder, the wallpaper among them. A look file never holds the picture itself. A file that already exists is not overwritten.

## Keyboard and screen readers

Every control can be reached with Tab and used with Enter or Space, with a ring on the one that has the keyboard. In the gallery: arrows, Home and End move, Enter applies, Delete moves to the trash after asking, F2 renames. Ctrl+F jumps to the search. Escape closes the menu or the sheet, clears the search, then closes the window.

Controls carry a name, a role and a state for screen readers, and messages are announced. Text and outlines are held to WCAG AA contrast on the window's surfaces with any theme. Nothing is told by colour alone, and the window follows iNiR's text size and animation settings.

## Without the window

| Command | What it does |
| --- | --- |
| `inir presets apply <name>` | Applies the preset with that name |
| `inir presets next`, `previous` | Applies the one after or before the last one applied |
| `inir presets random` | Applies a random one, not the last one |
| `inir presets undo` | Goes back to the look from before the last apply |
| `inir presets list` | Prints the names Presets last read |
| `inir presets toggle` | Opens or closes the window |

With the window closed, the result comes as a notification. `next`, `previous` and `random` choose from the folder chosen in the window, or from every folder when it shows All presets.

```kdl
Mod+Shift+P { spawn "inir" "presets" "toggle"; }
Mod+Shift+N { spawn "inir" "presets" "next"; }
```

## Files and trash

A preset is a file `<name>.look.json` in `~/.local/share/inir-presets`, inside a folder of its own or at the top. **Open presets folder** shows it in your file manager. If the folder cannot be read, the list says so and offers **Try again**.

**Presets folder** chooses another folder: the path must be absolute (or start with `~`), and Presets creates it and checks it can write there before using it; otherwise it says why and nothing changes. Choosing a folder does not move existing presets. A folder set by hand in Presets' plugin file (`~/.config/inir/plugins/presets.json`, `root`) that cannot be used is reported in the window instead of being replaced quietly by the default.

Deleted presets and folders go to `.trash` in that folder. **Trash** lists them with when they were moved; **Restore** puts an entry back where it was (a preset whose name is taken there stays in the trash, and the message says so), **Empty trash** (press it twice) deletes the entries Presets made for good. Anything else inside `.trash` is never touched.
