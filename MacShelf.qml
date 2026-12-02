import QtQuick
import qs.Commons
import qs.Commons as Commons

// derek.dock: the macOS-style shelf behind the dock's icons, a rounded,
// see-through slab floating just off the screen edge. hyprglass turns what
// this draws into Liquid Glass (hg.layer "omarchy-dock" in
// ~/.config/hypr/hyprglass.lua); without hyprglass, Hyprland blurs it.
// It tints with the theme's background and fades with a theme switch.
Rectangle {
  id: shelf

  property var dockWindow: null

  // Reaches past the icons' slots by the dock's shelfPad on every side.
  readonly property int pad: dockWindow && dockWindow.shelfPad !== undefined ? dockWindow.shelfPad : 0
  anchors.fill: parent
  anchors.margins: -pad
  radius: dockWindow ? Math.round((dockWindow.slotSize + pad * 2) * 0.36) : 18
  antialiasing: true

  property color tint: Commons.Color.background
  property color edge: Commons.Color.foreground
  Behavior on tint { ColorAnimation { duration: Style.duration(250); easing.type: Easing.OutCubic } }
  Behavior on edge { ColorAnimation { duration: Style.duration(250); easing.type: Easing.OutCubic } }

  color: Util.alpha(tint, 0.3)
  border.width: 1
  border.color: Util.alpha(edge, 0.12)

}
