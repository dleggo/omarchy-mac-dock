# macOS-style dock for Omarchy

![The dock: a Liquid Glass shelf with running dots, a divider and a Trash](docs/screenshot.png)

A clone of Omarchy's stock dock (`omarchy.dock`, from Omarchy 4.6.0rc3), kept as
close to stock as it can be. It adds:

- room on the stock glassy shelf: it wraps the icons with padding on every side
  and floats just off the screen edge, so the running dots sit inside it
  (`shelfPad` in `DockWindow.qml`). The shelf is the stock one, so
  `omarchy dock background glassy|auto|none` still chooses when it shows. For
  Liquid Glass rather than Hyprland's blur, set up
  [hyprglass](https://github.com/hyprnux/hyprglass) too (below).
- running dots, hover name labels, and a divider before running apps that
  aren't pinned (`MacSlotDecor.qml`)
- a Trash at the far end (`MacTrash.qml`). Files dropped on it go to the
  freedesktop trash via `gio trash` (restorable from Folio). Clicking it opens the
  trash in Folio. Dragging a file to the screen edge slides an auto-hidden dock out.
- floating windows don't hide it. With `omarchy dock visibility first-app`
  the dock stays out until the workspace has a tiled window, as on a Mac
  (`tiledOccupied` in `DockWindow.qml`). A floating window near the bottom
  edge sits under the dock.
- two fixes the clone needs, both in `Dock.qml`, because Omarchy hands cloned
  plugins a cut-down shell API:
  - it has no `shellConfig`, so the clone reads the `dock` section of
    `~/.config/omarchy/shell.json` itself. Without it the clone ignores your
    pins, visibility and position.
  - it has no app library unless the plugin is a menu, so the clone runs its
    own copy of the shell's `AppLibrary`. Without it clicking an app only
    pulses its icon, and the app grid is empty. The one thing missing is the
    "launching" notice for a slow app, which Omarchy doesn't let a dock clone
    show.
- a fix for a stock bug: after a display disconnects and comes back (some
  monitors drop off whenever the screen locks), the dock could stay hidden
  until the shell restarted. It looks up its Hyprland monitor again whenever
  the monitor list changes (`DockWindow.qml`, `DockMovePreview.qml`).

The stock files are untouched except `Dock.qml`, `DockWindow.qml` and
`DockMovePreview.qml`, whose edits are commented `mac.dock:`. The `mac/*.patch` files show every edit, and
`mac/base/` is the stock dock they were made against.

## Requirements

- Omarchy 4.6 or later (the Quickshell-based shell with plugins)
- optional: [hyprglass](https://github.com/hyprnux/hyprglass), with layer glass
  turned on for the `omarchy-dock` layer. Without it the shelf gets Omarchy's
  own glassy dock blur.

## Install

### 1. Set up hyprglass (optional)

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

  -- Clear Apple-like glass: hyprglass's "pomme" preset with a crisp lens rim,
  -- sized for a small surface, and most of its frosting taken out.
  hg.preset("dock", {
    inherits = "pomme",
    edge_height = 20,
    edge_thickness_px = 14,
    fresnel_reflection = 0.3,
    blur_strength = 0.25,                 -- ~3px (pomme: 1.0, ~12px)
    brightness = 1.0,                     -- pomme dims light themes to 0.8
    contrast = 1.0,
    light = { tint_color = 0xffffff14 },  -- ~8% white wash (pomme: ~42%)
    dark = { tint_color = 0x1a1a1a14 },   -- ~8% charcoal wash (pomme: ~29%)
  })

  -- The dock's layer runs along the whole screen edge; contour masking gives the
  -- shelf, the hover labels and the dock menus each their own glass edge. The
  -- shelf's fill is ~12% alpha, so the threshold sits below it.
  hg.layer("omarchy-dock", { preset = "dock", mask_mode = "contour", mask_threshold = 0.05 })
end
```

After a Hyprland upgrade, run `hyprpm update` to rebuild hyprglass. Until you
do, it pauses itself and the dock falls back to Omarchy's own glassy blur.

### 2. Add the dock

    omarchy plugin add https://github.com/dleggo/omarchy-mac-dock --enable

The plugin's id is `mac.dock` and it declares itself a clone of `omarchy.dock`,
so enabling it replaces the stock dock. Your pins, visibility, position and
background still come from Omarchy's usual dock settings (`omarchy dock ...`).
For a shelf that is always there, as on macOS:

    omarchy dock background glassy

## Staying current

This plugin is rebased routinely onto Omarchy's stock dock after Omarchy
updates, so it picks up upstream dock changes. Pull the latest with:

    omarchy plugin update mac.dock

## Tuning

After editing any QML here, run `omarchy restart shell`: the shell keeps a
plugin's old code.

- padding between the icons and the shelf edge: `shelfPad` in `DockWindow.qml`
  (`Style.spacing.md`, on top of the slots' own inset)
- float above the edge: `gap` in `DockWindow.qml` (`Style.spacing.md + shelfPad`;
  keep the `+ shelfPad`)
- shelf fill and corner radius: the `color` / `radius` lines on the shelf in
  `DockWindow.qml`. The fill is 12% of the theme background (stock: 35%), for
  clear glass. Keep it above the hyprglass `mask_threshold`, or the glass goes.
- how frosted the glass is: `blur_strength` and `tint_color` in the `dock` preset
- dots, labels and the divider: `MacSlotDecor.qml`
- the rest of the glass: the `dock` preset in your hyprglass config. See the
  [hyprglass options](https://github.com/hyprnux/hyprglass#configuration).

## Undo

    omarchy plugin disable mac.dock     # the stock dock comes back
    omarchy plugin remove mac.dock      # delete the clone

Then remove the `hg.layer("omarchy-dock", ...)` line from your Hyprland config.

## License

MIT. Most of the code is Omarchy's stock dock, © David Heinemeier Hansson, under
Omarchy's MIT license. See [LICENSE](LICENSE).
