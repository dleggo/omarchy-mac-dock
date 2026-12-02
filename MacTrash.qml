import QtQuick
import QtQuick.Shapes
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons

// derek.dock: the Trash at the far end of the dock, past a divider, as on
// macOS. Files dropped on it go to the freedesktop trash (gio trash), the same
// one Folio shows and restores from, so nothing is ever deleted outright. A
// click opens the trash in Folio. A file dragged to the screen edge brings an
// auto-hidden dock out to take it: while a drag is on, the pointer sends no
// hover, so the edge's own HoverHandler never sees it.
Item {
  id: trash

  property var dockWindow: null   // DockWindow
  property var hover: null        // DockWindow's body HoverHandler
  property Item edge: null        // DockWindow's edge trigger

  readonly property bool vertical: !!dockWindow && dockWindow.vertical
  readonly property int slotSize: dockWindow ? dockWindow.slotSize : 53
  readonly property int iconSize: dockWindow ? dockWindow.iconSize : 39
  readonly property int inset: dockWindow ? dockWindow.iconInset : 7
  readonly property string trashFiles: (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/Trash/files"
  readonly property bool full: contents.count > 0

  // What MacSlotDecor reads off a slot. Not an app, so no index.
  readonly property int index: -1
  readonly property bool hovered: mouse.containsMouse && !!dockWindow && !dockWindow.hoverStale && !dockWindow.dragging
  // Steps aside with the apps when one from the app grid is dropped in.
  property real displayedShift: dockWindow && dockWindow.insertIndex >= 0 ? slotSize / 2 : 0
  Behavior on displayedShift {
    enabled: !!trash.dockWindow && trash.dockWindow.animateShifts
    NumberAnimation { duration: Style.duration(150); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
  }

  width: slotSize
  height: slotSize

  FolderListModel {
    id: contents
    folder: "file://" + trash.trashFiles
    showDirs: true
    showDotAndDotDot: false
    showHidden: true
    showOnlyReadable: false
  }

  // The divider before the Trash, in the gap between it and the last app.
  Rectangle {
    width: trash.vertical ? Math.round(trash.slotSize * 0.55) : 1
    height: trash.vertical ? 1 : Math.round(trash.slotSize * 0.55)
    x: trash.vertical ? (trash.slotSize - width) / 2 : 0
    y: trash.vertical ? 0 : (trash.slotSize - height) / 2
    color: Util.alpha(Commons.Color.foreground, 0.22)
  }

  // A drawn bin, like the drawn grid of the apps button at the other end, so
  // it is crisp in any icon theme and takes the bar's colour. Full, it gets
  // a light fill and ribs; a file over it lifts it and turns it the accent.
  Item {
    id: glyph

    x: trash.inset
    y: trash.inset
    width: trash.iconSize
    height: trash.iconSize
    scale: binDrop.containsDrag ? 1.2 : 1
    transformOrigin: trash.dockWindow ? trash.dockWindow.popOrigin : Item.Bottom
    Behavior on scale { NumberAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic } }
    transform: Translate {
      x: trash.vertical ? 0 : trash.displayedShift
      y: trash.vertical ? trash.displayedShift : 0
    }

    property color tint: binDrop.containsDrag ? Commons.Color.accent : Commons.Color.bar.text
    Behavior on tint { ColorAnimation { duration: Style.duration(150); easing.type: Easing.OutCubic } }

    Shape {
      id: bin
      anchors.fill: parent
      preferredRendererType: Shape.CurveRenderer
      // The paths are drawn on a 24-unit square.
      readonly property real k: width / 24

      ShapePath {
        strokeWidth: -1
        strokeColor: "transparent"
        fillColor: trash.full ? Util.alpha(glyph.tint, 0.3) : "transparent"
        scale: Qt.size(bin.k, bin.k)
        PathSvg { path: "M6 7l1 13h10l1-13z" }
      }

      ShapePath {
        strokeColor: glyph.tint
        strokeWidth: 1.7 * bin.k
        fillColor: "transparent"
        capStyle: ShapePath.RoundCap
        joinStyle: ShapePath.RoundJoin
        scale: Qt.size(bin.k, bin.k)
        PathSvg { path: "M4 7h16M9 7V4h6v3M6 7l1 13h10l1-13" + (trash.full ? "M10 11v5M14 11v5" : "") }
      }
    }
  }

  MacSlotDecor {
    dockWindow: trash.dockWindow
    slot: trash
    hover: trash.hover
    label: "Trash"
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    acceptedButtons: Qt.LeftButton
    onClicked: {
      if (trash.dockWindow) trash.dockWindow.closeMenu()
      Util.execArgv(["folio", trash.trashFiles])
    }
  }

  // Files dropped on the bin. Taken as a copy when the app offers one, so it
  // never deletes anything itself; gio does the move.
  DropArea {
    id: binDrop
    anchors.fill: parent
    keys: ["text/uri-list"]
    onEntered: trash.reveal()
    onExited: hideLater.restart()
    onDropped: function(drop) {
      var uris = []
      for (var i = 0; i < drop.urls.length; i++) {
        var uri = String(drop.urls[i])
        if (uri.indexOf("file:///") === 0) uris.push(uri)
      }
      hideLater.restart()
      if (uris.length === 0) {
        drop.accepted = false
        return
      }
      drop.accept(drop.supportedActions & Qt.CopyAction ? Qt.CopyAction : drop.proposedAction)
      trash.moveToTrash(uris)
    }
  }

  // The screen edge: a file dragged there brings the dock out. Dropping on
  // the edge itself does nothing.
  DropArea {
    id: edgeDrop
    parent: trash.edge
    anchors.fill: parent
    keys: ["text/uri-list"]
    onEntered: trash.reveal()
    onExited: hideLater.restart()
    onDropped: function(drop) {
      drop.accepted = false
      hideLater.restart()
    }
  }

  function reveal() {
    hideLater.stop()
    if (dockWindow && dockWindow.autohide && dockWindow.shown) dockWindow.revealed = true
  }

  // Once the drag has left both the bin and the edge, or dropped, an
  // auto-hidden dock tucks away again unless something else holds it.
  Timer {
    id: hideLater
    interval: 300
    onTriggered: {
      var w = trash.dockWindow
      if (!w || !w.autohide || binDrop.containsDrag || edgeDrop.containsDrag) return
      if (trash.hover && trash.hover.hovered) return
      if (w.menuOpen || w.dragging || w.movingDock || w.holdOpen) return
      w.revealed = false
    }
  }

  property var pending: []

  function moveToTrash(uris) {
    pending = pending.concat(uris)
    if (!trashProc.running) runPending()
  }

  function runPending() {
    if (pending.length === 0) return
    trashProc.command = ["gio", "trash", "--"].concat(pending)
    pending = []
    trashProc.running = true
  }

  Process {
    id: trashProc
    stderr: StdioCollector { id: trashErrors }
    onExited: function(exitCode) {
      if (exitCode !== 0)
        Util.execArgv(["omarchy-notification-send", "-g", "󰩹", "Couldn't move to the trash", trashErrors.text.trim()])
      // Deferred: the process still reports running while it signals exit.
      Qt.callLater(trash.runPending)
    }
  }
}
