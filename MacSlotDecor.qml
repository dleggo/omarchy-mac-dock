import QtQuick
import qs.Commons
import qs.Commons as Commons

// derek.dock: the macOS touches on one dock slot. The running dot between the
// icon and the screen edge, the app's name over the icon on hover, the divider
// before running apps that are not kept in the dock, and the magnification the
// slot's icon reads for its scale. Slots keep their size, so the stock drag,
// drop and reorder reckoning is untouched; icons only grow into the padding
// between them and out past the shelf, away from the screen edge.
Item {
  id: decor

  property var dockWindow: null   // DockWindow
  property var slot: null         // the AppSlot or AppsSlot this sits in
  property var hover: null        // DockWindow's body HoverHandler
  property var item: null         // the dock item (key, pinned, windows); null for the apps button
  property string label: ""

  anchors.fill: parent

  readonly property bool vertical: !!dockWindow && dockWindow.vertical
  readonly property string position: dockWindow ? dockWindow.position : "bottom"
  readonly property int inset: dockWindow ? dockWindow.iconInset : 7
  readonly property int iconSize: dockWindow ? dockWindow.iconSize : 39
  readonly property int pad: dockWindow && dockWindow.shelfPad !== undefined ? dockWindow.shelfPad : 0
  readonly property real shift: slot && slot.displayedShift !== undefined ? slot.displayedShift : 0

  // Magnification: the icon under the pointer grows to `peak`, its neighbours
  // less along a cosine falloff that ends `reach` away. Off (peak 1) at the
  // user's request; 1.4 is the most that keeps two icons from touching.
  readonly property real peak: 1
  readonly property real reach: dockWindow ? dockWindow.slotSize * 2 : 106
  readonly property bool tracking: !!hover && hover.hovered && !!dockWindow
    && !dockWindow.dragging && !dockWindow.hoverStale && !dockWindow.menuOpen && !dockWindow.tucked
  readonly property real distance: {
    if (!tracking || !slot) return reach
    var at = hover.point.position
    var along = vertical ? at.y : at.x
    var center = vertical ? slot.y + slot.height / 2 : slot.x + slot.width / 2
    return Math.abs(along - center)
  }
  readonly property real magnification: Style.reduceMotion || distance >= reach ? 1
    : 1 + (peak - 1) * (0.5 + 0.5 * Math.cos(Math.PI * distance / reach))

  // Running dot, centred in the shelf's padding between the icon and the
  // shelf's screen-side edge, which lies `pad` beyond the slot.
  Rectangle {
    id: dot

    readonly property int size: Math.max(3, Math.round(decor.inset * 0.6))
    readonly property real middle: (decor.inset + decor.pad - size) / 2

    visible: !!decor.item && !!decor.item.windows && decor.item.windows.length > 0
    width: size
    height: size
    radius: size / 2
    color: Util.alpha(Commons.Color.foreground, 0.75)
    x: !decor.vertical ? (decor.width - size) / 2
      : decor.position === "left" ? middle - decor.pad : decor.width - decor.inset + middle
    y: decor.vertical ? (decor.height - size) / 2
      : decor.position === "top" ? middle - decor.pad : decor.height - decor.inset + middle
    transform: Translate {
      x: decor.vertical ? 0 : decor.shift
      y: decor.vertical ? decor.shift : 0
    }
  }

  // Divider between the apps kept in the dock and the running ones that are
  // not, drawn in the gap before this slot.
  Rectangle {
    readonly property var items: decor.dockWindow && decor.dockWindow.dock ? decor.dockWindow.dock.items : []
    readonly property int index: decor.slot && decor.slot.index !== undefined ? decor.slot.index : -1
    readonly property bool afterPinned: index > 0 && !!items[index - 1] && items[index - 1].pinned

    visible: !!decor.item && !decor.item.pinned && afterPinned
    width: decor.vertical ? Math.round(decor.width * 0.55) : 1
    height: decor.vertical ? 1 : Math.round(decor.height * 0.55)
    x: decor.vertical ? (decor.width - width) / 2 : 0
    y: decor.vertical ? 0 : (decor.height - height) / 2
    color: Util.alpha(Commons.Color.foreground, 0.22)
  }

  // The app's name over the icon while the pointer is on it, as macOS shows it.
  Rectangle {
    id: tag

    // Clear of whichever reaches further inward: the shelf, or a magnified icon.
    readonly property real lift: Math.max(decor.inset + decor.iconSize * decor.magnification,
      decor.inset * 2 + decor.iconSize + decor.pad) + Style.spacing.lg

    opacity: !!decor.slot && decor.slot.hovered && decor.label !== "" && decor.tracking ? 1 : 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: Style.duration(90); easing.type: Easing.OutCubic } }

    width: name.implicitWidth + Style.spacing.xl * 2
    height: name.implicitHeight + Style.spacing.sm * 2
    radius: Math.round(height * 0.35)
    color: Commons.Color.tooltip.background
    border.width: 1
    border.color: Util.alpha(Commons.Color.foreground, 0.12)

    x: !decor.vertical ? (decor.width - width) / 2 + decor.shift
      : decor.position === "left" ? lift : decor.width - lift - width
    y: decor.vertical ? (decor.height - height) / 2 + decor.shift
      : decor.position === "top" ? lift : decor.height - lift - height

    Text {
      id: name
      anchors.centerIn: parent
      text: decor.label
      color: Commons.Color.tooltip.text
      // A sans label, as macOS draws it, whatever the shell's own font.
      font.family: "sans-serif"
      font.pixelSize: Style.font.body
    }
  }
}
