import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland._Screencopy
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Fenster-Bahn — Overlay (M4: freie Bahn, Rahmen, sanftes Zentrieren).
Item {
  id: root

  property var shell: null
  property string omarchyPath: Quickshell.env("OMARCHY_PATH") || ""
  property var manifest: null
  property bool opened: false

  // Farben folgen dem aktiven Theme
  property int stripWidth: 1
  property color railColor: Qt.alpha(Commons.Color.background, 0.90)
  property color accent: Commons.Color.accent
  property color cardBorder: Qt.alpha(Commons.Color.muted, 0.60)
  property color legendBg: Qt.alpha(Commons.Color.background, 0.72)
  property color fallbackBg: Commons.Color.background
  property color textColor: Commons.Color.menu.text
  property color mutedColor: Commons.Color.muted

  // Einheits-Seitenverhaeltnis = das des Displays, auf dem das Overlay liegt.
  readonly property real dispAspect: (win.screen && win.screen.width > 0 && win.screen.height > 0)
    ? (win.screen.width / win.screen.height) : (16/9)

  property var cards: []
  property int activeWsId: -1
  property int selectedIndex: 0

  readonly property var appLibrary: root.shell ? root.shell.appLibrary : null

  // Eigene Strings (de/en), folgen der Systemsprache
  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  // Shell-Dispatcher fuer hyprctl-Sequenzen
  Process { id: dispatcher }

  function iconSource(appId) {
    var v = String(appId || "")
    if (root.appLibrary && typeof root.appLibrary.iconSource === "function") {
      var s = root.appLibrary.iconSource(v)
      if (s && String(s).length) return s
    }
    if (v.length) { var p = Quickshell.iconPath(v, true); if (p && String(p).length) return p }
    return Quickshell.iconPath("application-x-executable", true)
  }

  function buildCards() {
    var out = []
    try { Hyprland.refreshToplevels() } catch (e) {}
    var tls = Hyprland.toplevels.values
    var mon = Hyprland.focusedMonitor
    var active = mon && mon.activeWorkspace ? mon.activeWorkspace.id : -1
    root.activeWsId = active
    for (var i = 0; i < tls.length; i++) {
      var tl = tls[i]
      var ipc = tl.lastIpcObject || {}
      var size = ipc.size || [0, 0]
      var w = size[0] || 0, h = size[1] || 0
      if (w <= 0 || h <= 0) { w = 1600; h = 1000 }
      var wsId = tl.workspace ? tl.workspace.id : -1
      var wsName = tl.workspace ? String(tl.workspace.name || "") : ""
      var isMin = wsName === "special:minimized"
      var title = String(tl.title || ipc.title || "").trim()
      var cls = String(ipc.initialClass || ipc.class || (tl.wayland && tl.wayland.appId) || "").trim()
      if (!title.length) title = cls.length ? cls : "Fenster"
      out.push({
        source: tl.wayland ? tl.wayland : null,
        address: String(tl.address || ""),
        title: title, cls: cls,
        icon: root.iconSource(cls),
        aspect: w / h, wsId: wsId, wsName: wsName, minimized: isMin,
        fs: (ipc.fullscreen || 0),
        rank: (wsId === active) ? 0 : (isMin ? 2 : 1)
      })
    }
    out.sort(function (a, b) { return (a.rank - b.rank) || ((a.wsId||0)-(b.wsId||0)) })
    return out
  }

  // Sanftes Zentrieren des Index in der Bahn-Mitte (horizontal voll => schon mittig,
  // vertikal per contentY-Animation).
  function centerIndex(i, animate) {
    if (!railView || i < 0 || i >= railView.count) return
    var it = railView.itemAtIndex(i)
    if (!it) { railView.positionViewAtIndex(i, ListView.Center); return }
    var target = it.y - (railView.height - it.height) / 2
    target = Math.max(railView.originY, Math.min(railView.originY + railView.contentHeight - railView.height, target))
    if (target < railView.originY) target = railView.originY
    if (animate && railView.height > 0) {
      anim.from = railView.contentY
      anim.to = target
      anim.restart()
    } else {
      railView.contentY = target
    }
  }

  function activate(card) {
    if (!card) return
    var a = String(card.address || ""); if (a.indexOf("0x") !== 0) a = "0x" + a
    var t = 'window = "address:' + a + '"'; var steps = []
    // Sprung ohne Animation
    steps.push('hl.dsp.window.set_prop({ prop = "no_anim", value = "1", ' + t + ' })')
    // Auf den aktiven Workspace holen (der Ort, von dem die Bahn oeffnete)
    if (root.activeWsId >= 1) {
      steps.push('hl.dsp.window.move({ workspace = "' + root.activeWsId + '", follow = true, ' + t + ' })')
    }
    // Minimized-Tag aufraeumen
    if (card.minimized && card.wsId >= 1) {
      steps.push('hl.dsp.window.tag({ window = "address:' + a + '", tag = "-omarchy-minimized-from-' + card.wsId + '" })')
    }
    // Schwebend + maximiert unter der Bar (Omarchy 'Full width'), nur wenn nicht schon maximiert
    steps.push('hl.dsp.window.float({ action = "on", ' + t + ' })')
    if (card.fs !== 1) {
      steps.push('hl.dsp.window.fullscreen({ mode = "maximized", ' + t + ' })')
    }
    steps.push('hl.dsp.focus({ ' + t + ' })')
    steps.push('hl.dsp.window.alter_zorder({ mode = "top", ' + t + ' })')
    var cmd = steps.map(function (s) { return "hyprctl dispatch " + "'" + s + "'" }).join(" && ")
    cmd += '; sleep 0.5; hyprctl dispatch \'hl.dsp.window.set_prop({ prop = \"no_anim\", value = \"unset\", ' + t + ' })\''
    dispatcher.command = ["bash", "-c", cmd]
    dispatcher.running = true
    root.close()
  }

  function open(payloadJson) {
    root.cards = root.buildCards(); root.opened = true; root.selectedIndex = 0
    Qt.callLater(function () { railView.forceActiveFocus(); centerIndex(0, false) })
  }
  function close() { root.opened = false }

  Connections {
    target: Hyprland
    function onRawEvent(event) {
      if (!root.opened) return
      var n = event ? String(event.name) : ""
      if (n.indexOf("window") === 0 || n.indexOf("workspace") === 0 || n.indexOf("create") === 0
          || n.indexOf("destroy") === 0 || n.indexOf("monitor") === 0 || n === "fullscreen") {
        root.cards = root.buildCards()
        if (root.selectedIndex >= root.cards.length) root.selectedIndex = Math.max(0, root.cards.length - 1)
      }
    }
  }

  OverlayWindow {
    id: win
    shown: root.opened
    MouseArea { anchors.fill: parent; onClicked: root.close() }

    Rectangle {
      id: rail
      width: parent.width * 0.5
      height: parent.height
      anchors.horizontalCenter: parent.horizontalCenter
      color: root.railColor
      border.width: 0
      Rectangle { anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom; width: root.stripWidth; color: root.accent }
      Rectangle { anchors.right: parent.right; anchors.top: parent.top; anchors.bottom: parent.bottom; width: root.stripWidth; color: root.accent }

      // contentY-Animation fuer sanftes Zentrieren
      NumberAnimation {
        id: anim
        target: railView
        property: "contentY"
        duration: Style.duration(220)
        easing.type: Easing.OutCubic
      }

      ListView {
        id: railView
        anchors.fill: parent
        anchors.margins: 10
        model: root.cards
        clip: true
        spacing: 12
        snapMode: ListView.NoSnap
        boundsBehavior: Flickable.StopAtBounds
        maximumFlickVelocity: 3000
        flickDeceleration: 1500
        focus: root.opened

        Keys.onUpPressed: { if (root.selectedIndex > 0){ root.selectedIndex-=1; centerIndex(root.selectedIndex, true) } event.accepted = true }
        Keys.onDownPressed: { if (root.selectedIndex < root.cards.length-1){ root.selectedIndex+=1; centerIndex(root.selectedIndex, true) } event.accepted = true }
        Keys.onReturnPressed: { if (root.selectedIndex>=0 && root.selectedIndex<root.cards.length) root.activate(root.cards[root.selectedIndex]) }
        Keys.onEscapePressed: root.close()

        // Auswahl = mittigste Karte beim freien Scrollen
        onContentYChanged: pickCenter()
        onHeightChanged: pickCenter()
        function pickCenter(){
          var c = railView.height / 2
          var best = -1, bestD = 1e9
          for (var i = 0; i < root.cards.length; i++) {
            var it = railView.itemAtIndex(i)
            if (!it) continue
            var screenCenter = it.y - railView.contentY + it.height / 2
            var d = Math.abs(screenCenter - c)
            if (d < bestD) { bestD = d; best = i }
          }
          if (best >= 0) root.selectedIndex = best
        }

        delegate: Item {
          id: cell
          clip: true
          width: railView.width
          height: width / root.dispAspect
          readonly property bool selected: root.selectedIndex === index

          // Live-Fenster: auf Kartengroesse skaliert (cover), damit auch
          // kleine/tiling Fenster die Karte fullen statt briefmarkengross zu sein.
          ScreencopyView {
            id: live
            anchors.centerIn: parent
            visible: modelData.source !== null
            live: cell.selected   // nur mittige live (Performance); andere zeigen letzten Frame
            width: sourceSize.width > 0 ? sourceSize.width : cell.width
            height: sourceSize.height > 0 ? sourceSize.height : cell.height
            readonly property real coverScale: (width > 0 && height > 0)
              ? Math.max(cell.width / width, cell.height / height) : 1
            transform: Scale {
              origin.x: live.width / 2
              origin.y: live.height / 2
              xScale: live.coverScale
              yScale: live.coverScale
            }
          }
          Binding {
            target: live
            property: "captureSource"
            value: modelData.source
            when: modelData.source !== null && modelData.source !== undefined
            restoreMode: Binding.RestoreNone
          }

          // Fallback-Icon, wenn kein Bild
          Rectangle { anchors.fill: parent; visible: !live.hasContent; color: root.fallbackBg }
          Image {
            visible: !live.hasContent
            anchors.centerIn: parent; width: 64; height: 64; sourceSize.width:128; sourceSize.height:128
            source: modelData.icon; fillMode: Image.PreserveAspectFit; smooth: true
          }

          // Rahmen IMMER sichtbar, ganz obenauf (ueber Legende), duenn
          Rectangle {
            anchors.fill: parent
            z: 12
            color: "transparent"
            radius: 6
            border.width: cell.selected ? 2 : 1
            border.color: cell.selected ? root.accent : root.cardBorder
          }

          // Legende unten
          Rectangle {
            z: 11
            anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
            height: 24; color: root.legendBg
            Text { anchors.left: parent.left; anchors.leftMargin: 8; anchors.right: parent.right; anchors.rightMargin: 8
              anchors.verticalCenter: parent.verticalCenter
              textFormat: Text.PlainText; elide: Text.ElideRight; color: root.textColor; font.pixelSize: 12
              text: (modelData.minimized ? strings.t("rail.minimized") + " \u00b7 " : "") + modelData.title
            }
          }
          MouseArea { anchors.fill: parent; z: 30; onClicked: { root.selectedIndex = index; root.activate(modelData) } }
        }
      }

    }
  }
}
