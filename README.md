# macOS-style dock for Omarchy

![The dock: a rounded Liquid Glass shelf with running dots, a divider and a Trash](docs/screenshot.png)

A clone of Omarchy's stock dock (`omarchy.dock`, from Omarchy 4.6.0rc2) with:

- a rounded Liquid Glass shelf floating just off the screen edge, in place of the
  stock mist (`MacShelf.qml`). The glass itself comes from
  [hyprglass](https://github.com/hyprnux/hyprglass), so set that up too (below).
- running dots, hover name labels, optional magnification (off by default), and a
  divider before running apps that aren't pinned (`MacSlotDecor.qml`)
- a Trash at the far end (`MacTrash.qml`). Files dropped on it go to the
  freedesktop trash via `gio trash` (restorable from Folio). Clicking it opens the
  trash in Folio. Dragging a file to the screen edge slides an auto-hidden dock out.
- a fix the clone needs: Omarchy gives cloned plugins a shell API without
  `shellConfig`, so `Dock.qml` reads the `dock` section of
  `~/.config/omarchy/shell.json` itself. Without it the clone ignores your pins,
  visibility and position.

The stock files are untouched except `Dock.qml` and `DockWindow.qml`. The
`mac/*.patch` files show those edits, and `mac/base/` is the stock dock they were
made against.

## Requirements

- Omarchy 4.6 or later (the Quickshell-based shell with plugins)
- [hyprglass](https://github.com/hyprnux/hyprglass), with layer glass turned on
  for the `omarchy-dock` layer. Without it the shelf is a flat translucent tint.

## Install

### 1. Set up hyprglass

Install it with hyprpm, which builds it against your Hyprland version:

    hyprpm add https://github.com/hyprnux/hyprglass
    hyprpm enable hyprglass

Have Hyprland load hyprpm plugins at login, in `~/.config/hypr/autostart.lua`:

```lua
o.exec_on_start("hyprpm reload -n")
```

Then give the dock's layer glass. Put this in a file Hyprland loads, such as
`~/.config/hypr/hyprland.lua` (or a `hyprglass.lua` you `require` from it):

```lua
if hl.plugin.hyprglass then
  local hg = hl.plugin.hyprglass

  hg.config({ layers = { enabled = true } })

  -- Apple-like glass: hyprglass's "pomme" preset with a crisp lens rim,
  -- sized for a small surface.
  hg.preset("dock", {
    inherits = "pomme",
    edge_height = 20,
    edge_thickness_px = 14,
    fresnel_reflection = 0.3,
  })

  -- The dock's layer runs along the whole screen edge; contour masking gives the
  -- shelf, the hover labels and the dock menus each their own glass edge.
  hg.layer("omarchy-dock", { preset = "dock", mask_mode = "contour", mask_threshold = 0.1 })
else
  -- hyprglass not loaded (e.g. after a Hyprland upgrade, before `hyprpm update`):
  -- frost the shelf with Hyprland's own blur instead.
  hl.layer_rule({ match = { namespace = "^omarchy-dock$" }, blur = true, ignore_alpha = 0.1 })
end
```

After a Hyprland upgrade, run `hyprpm update` to rebuild hyprglass. Until you
do, it pauses itself and the `else` blur takes over.

### 2. Add the dock

    omarchy plugin add https://github.com/dleggo/omarchy-mac-dock --enable

The plugin's id is `derek.dock` and it declares itself a clone of `omarchy.dock`,
so enabling it replaces the stock dock. Your pins, visibility and position still
come from Omarchy's usual dock settings (`omarchy dock ...`).

## Staying current

`mac/rebase.sh` 3-way merges a newer stock dock into the clone (`git merge-file`
against `mac/base/`). If the stock dock hasn't changed, it does nothing. On a
conflict it changes nothing, disables the clone (so the stock dock comes back),
and sends a notification. Run it by hand, or install it as hooks:

    omarchy hook install post-update ~/.config/omarchy/plugins/derek.dock/mac/derek-dock-rebase
    omarchy hook install post-boot   ~/.config/omarchy/plugins/derek.dock/mac/derek-dock-rebase

Pick one way to update. The rebase edits the plugin's files in place, so once it
has run, `omarchy plugin update derek.dock` can't fast-forward. If you'd rather
just pull this repo's updates, skip the hooks.

After editing any QML here, run `omarchy restart shell`: the shell keeps a
plugin's old code.

## Tuning

- magnification: `peak` / `reach` in `MacSlotDecor.qml` (off is `peak: 1`; 1.4 is
  the most before icons touch)
- shelf tint and border: `color` / `border.color` in `MacShelf.qml`
- padding between the icons and the shelf edge: `shelfPad` in `DockWindow.qml`
  (`Style.spacing.md`, on top of the slots' own inset)
- float above the edge: `gap` in `DockWindow.qml` (`Style.spacing.md + shelfPad`;
  keep the `+ shelfPad`)
- the glass itself: the `dock` preset in your hyprglass config. See the
  [hyprglass options](https://github.com/hyprnux/hyprglass#configuration).

## Undo

    omarchy plugin disable derek.dock     # the stock dock comes back
    omarchy plugin remove derek.dock      # delete the clone

Then remove the `hg.layer("omarchy-dock", ...)` line and the `else` blur block
from your Hyprland config.

## License

MIT. Most of the code is Omarchy's stock dock, © David Heinemeier Hansson, under
Omarchy's MIT license. See [LICENSE](LICENSE).
