# Presets

Open **Presets** from the app launcher in Material, iRiS or Waffle. It opens a window with three panes: folders, the list of presets, and the details of the chosen preset.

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

## Apply

Choose a preset and press **Apply** (or Enter). Only the settings the preset saved change; everything else stays as it is. **Groups to apply** lists the preset's groups, all ticked each time you choose a preset: untick one to leave that part of your desktop alone for this apply. **Also apply the wallpaper** appears when the wallpaper group is ticked and the preset holds one; leave it off to keep your current wallpaper. **Preview changes** runs the apply of the ticked groups without changing anything and lists what would change.

After an apply, **Undo last apply** (also in the message at the bottom) brings back the look from before it.

## Undo history

**Undo history** in the folders pane lists every look iNiR saved before an apply, an import or a restore, newest first, with when it was saved, why, the family and the wallpaper. **Go back** (press it twice to confirm) restores that look. Going back saves the look you have now first, so it shows in the history and can be undone too.

## Keyboard and IPC

Up and Down move through the list, Enter applies the chosen preset, Delete moves it to the trash after asking, F2 renames it, Ctrl+F jumps to the search. Escape clears the search, then closes a sheet, then closes the window.

- `inir presets apply <name>` opens the window and applies the preset with that name.
- `inir presets next` applies the preset after the one applied last, in name order; `inir presets random` applies a random one other than the last. Both choose from the folder chosen in the window (every folder when it shows All presets).
- `inir presets list` prints the preset names the window read the last time it was open.

## Change a preset

- **Update from current look**: pick the groups to read again from the current look; the others stay as saved.
- **Quick edit**: the preset as a Settings page. Named settings are grouped by section (Theme and colours, Style, Typography, Bar, Dock, Surfaces, Panels, Wallpaper), each with the control it needs: a switch, a slider with its unit, a row of choices or a menu, a colour swatch with its hex code, a font field that suggests installed fonts. A named setting the preset does not hold yet shows at its default, marked **Default**, for the preset's family and groups. **More settings** (folded) holds every other setting in the preset with a name made from it, such as "Dock › Icon size"; lists show how many items they hold. Search by name. **Remove** a setting so applying the preset leaves it as you have it; any other setting a saved group lacks goes back to its default, as look files hold only what differs from the defaults. **Kept as you have it** lists the removed ones; **Bring back** takes that setting's value from your current look when you save. **Revert** undoes a change; a value that is not valid blocks **Save**. Name, groups, family and wallpaper stay.
- **Duplicate** saves a copy named "<name> (copy)" in the same folder.
- **Edit saved groups**: untick a group to remove it from the preset.
- **Rename**, **Move** to another folder, **Delete**. A name that a preset file in that folder already has, even one that cannot be read, is refused with a message, and nothing is overwritten.

Right-click a folder to rename it or move it to the trash. In a narrow window one pane shows at a time, with a back button.

## Import a look file

The file icon beside **Save current look** asks for the full path of a `.look.json` (`~` works), such as one exported with `inir look export` or shared by someone, and a folder. Presets keeps the groups the file holds and names the preset after it; nothing on your desktop changes until you apply it. A file that is not a look file, or holds no group Presets keeps, is refused with a message.

## Files and trash

A preset is a file `<name>.look.json` in `~/.local/share/inir-presets`, inside a folder of its own or at the top. **Open presets folder** shows it in your file manager. If the folder cannot be read, the list says so and offers **Try again**.

**Presets folder** chooses another folder: the path must be absolute (or start with `~`), and Presets creates it and checks it can write there before using it; otherwise it says why and nothing changes. Choosing a folder does not move existing presets. A folder set by hand in Presets' plugin file (`~/.config/inir/plugins/presets.json`, `root`) that cannot be used is reported in the window instead of being replaced quietly by the default.

Deleted presets and folders go to `.trash` in that folder. **Trash** lists them with when they were moved; **Restore** puts an entry back where it was (a preset whose name is taken there stays in the trash, and the message says so), **Empty trash** (press it twice) deletes the entries Presets made for good. Anything else inside `.trash` is never touched.
