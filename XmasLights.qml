import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.Commons
import qs.Ui
import "Lights.js" as Lights

// Christmas lights for the bar. The widget itself is a small tree icon that
// switches the lights on and off; the lights hang in a separate click-through
// strip over the bar (LightsWindow), only in the stretches no widget uses.
//
// On/off is kept in $XDG_STATE_HOME/omarchy/xmas-lights ("on" or "off"), so it
// survives restarts and every monitor's bar follows the same switch.
BarWidget {
  id: root
  moduleName: "rejman.xmas-lights"

  readonly property string statePath: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/omarchy/xmas-lights"
  property bool lightsOn: true

  readonly property string paletteName: String(setting("palette", "classic"))
  readonly property int spacing: {
    var value = Number(setting("spacing", 26))
    return isFinite(value) ? Math.max(14, Math.min(80, Math.round(value))) : 26
  }
  readonly property bool adventOn: setting("advent", false) === true
  // Re-read the date now and then, so a new Advent Sunday lights a candle.
  property date today: new Date()
  readonly property int candlesLit: Lights.candlesLit(today)
  readonly property string barPosition: bar && bar.position ? String(bar.position) : "top"

  // The screen this bar instance sits on, learned from its own window.
  property var hostScreen: null
  readonly property bool underFullscreen: {
    var monitor = hostScreen ? Hyprland.monitorFor(hostScreen) : null
    var workspace = monitor ? monitor.activeWorkspace : null
    return !!workspace && !!workspace.hasFullscreen
  }

  property var strandList: []
  // Centre of the Advent candles along the strip, or -1 when there are none.
  property real candlesX: -1
  readonly property real candlesUnit: barSize / 26
  property string layoutKey: ""

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  function setLights(on) {
    lightsOn = on
    stateFile.setText(on ? "on\n" : "off\n")
  }

  // Everything drawn on the bar is a widget (an item with a moduleName). Their
  // spans along the strip are what the lights must stay clear of.
  function collect(item, content, offsetY, strip, out, depth) {
    var kids = item.children
    for (var i = 0; i < kids.length; i++) {
      var child = kids[i]
      if (!child || !child.visible || child.opacity <= 0.01) continue
      if (typeof child.moduleName === "string" && child.moduleName !== "") {
        if (child.width > 0 && child.height > 0) {
          var p = child.mapToItem(content, 0, 0)
          if (p.y - offsetY < strip && p.y + child.height - offsetY > 0)
            out.push({ x: p.x, width: child.width })
        }
        continue
      }
      if (depth < 40) collect(child, content, offsetY, strip, out, depth + 1)
    }
  }

  function scan() {
    var attached = root.QsWindow
    var win = attached ? attached.window : null
    var content = attached ? attached.contentItem : null
    if (!win || !content) return
    if (win.screen !== hostScreen) hostScreen = win.screen
    if (!lightsOn || vertical) {
      if (layoutKey !== "") { layoutKey = ""; strandList = []; candlesX = -1 }
      return
    }

    var strip = barSize
    var offsetY = barPosition === "bottom" ? content.height - strip : 0
    var rects = []
    collect(content, content, offsetY, strip, rects, 0)

    var gapList = Lights.gaps(rects, content.width, Style.spaceReal(10), spacing * 0.9)
    // The Advent candles stand at the right end of the rightmost run of
    // lights, and the bulbs stop a little short of them.
    var candlesAt = -1
    if (adventOn && gapList.length) {
      var last = gapList[gapList.length - 1]
      var candlesWidth = 28 * candlesUnit
      if (last.end - last.start >= candlesWidth) {
        candlesAt = Math.round(last.end - candlesWidth / 2)
        last.end -= candlesWidth + spacing * 0.4
        if (last.end - last.start < spacing * 0.9) gapList.pop()
      }
    }

    var strands = Lights.strands(gapList, spacing)
    var key = Lights.signature(strands, content.width, strip) + "|" + spacing + "|" + candlesAt
    if (key !== layoutKey) {
      layoutKey = key
      strandList = strands
      candlesX = candlesAt
    }
  }

  onLightsOnChanged: scan()
  onSpacingChanged: scan()
  onAdventOnChanged: scan()
  Component.onCompleted: Qt.callLater(scan)

  FileView {
    id: stateFile
    path: root.statePath
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: root.lightsOn = text().trim() !== "off"
  }

  // Widgets come, go and change width (the clock, the tray); a light rescan
  // keeps the gaps current. Repaints happen only when the gaps really move.
  Timer {
    interval: 1500
    repeat: true
    running: root.lightsOn && !root.vertical
    triggeredOnStart: true
    onTriggered: root.scan()
  }

  LazyLoader {
    active: root.lightsOn && !root.vertical && root.hostScreen !== null

    LightsWindow {
      screen: root.hostScreen
      visible: !root.underFullscreen && (root.strandList.length > 0 || root.candlesX >= 0)
      strands: root.strandList
      stripHeight: root.barSize
      barPosition: root.barPosition
      paletteName: root.paletteName
      spacing: root.spacing
      candlesX: root.candlesX
      candlesUnit: root.candlesUnit
      candlesLit: root.candlesLit
    }
  }

  Timer {
    interval: 10 * 60 * 1000
    repeat: true
    running: root.adventOn
    onTriggered: root.today = new Date()
  }

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: ""
    slotSize: Style.bar.statusSlot
    // Theme colours only: the bar's own foreground when on, dimmed when off.
    useActiveColor: false
    foreground: {
      var base = root.bar ? root.bar.barForeground : Color.foreground
      return root.lightsOn ? base : Qt.darker(base, 1.55)
    }
    tooltipText: root.lightsOn ? strings.t("tooltip.on") : strings.t("tooltip.off")
    onPressed: root.setLights(!root.lightsOn)
  }
}
