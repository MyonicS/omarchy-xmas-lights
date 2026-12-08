import QtQuick
import Quickshell
import Quickshell.Wayland
import "Lights.js" as Lights

// A click-through strip laid over the bar on one screen. It paints a wire
// with steadily glowing bulbs in the bar's empty stretches (`strands`) and
// takes no input, so every click still lands on the bar or the window below.
PanelWindow {
  id: win

  property var strands: []
  property int stripHeight: 26
  property string barPosition: "top"
  property string paletteName: "classic"
  property int spacing: 26
  property color wireColor: "#66756a"
  property real candlesX: -1
  property real candlesUnit: 1
  property int candlesLit: 0

  color: "transparent"
  surfaceFormat.opaque: false
  exclusionMode: ExclusionMode.Ignore
  anchors {
    top: win.barPosition !== "bottom"
    bottom: win.barPosition === "bottom"
    left: true
    right: true
  }
  implicitHeight: stripHeight
  mask: Region {}

  WlrLayershell.namespace: "rejman-xmas-lights"
  WlrLayershell.layer: WlrLayer.Top
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

  onStrandsChanged: canvas.requestPaint()
  onPaletteNameChanged: canvas.requestPaint()
  onSpacingChanged: canvas.requestPaint()

  Canvas {
    id: canvas
    anchors.fill: parent
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    onPaint: {
      var ctx = getContext("2d")
      ctx.reset()
      ctx.clearRect(0, 0, width, height)

      var h = height
      var hookY = Math.round(h * 0.2)
      var sag = Math.max(2, h * 0.1)
      var capH = Math.max(2, Math.round(h * 0.09))
      var bulbH = Math.max(6, Math.round(h * 0.32))
      var bulbW = bulbH * 0.62
      var glowR = bulbH * 1.35
      var colors = Lights.palette(win.paletteName)

      for (var i = 0; i < win.strands.length; i++) {
        var s = win.strands[i]

        // The wire, drooping between hooks.
        var points = [s.start].concat(s.hooks)
        if (s.end > s.hooks[s.hooks.length - 1]) points.push(s.end)
        ctx.beginPath()
        ctx.strokeStyle = win.wireColor
        ctx.lineWidth = 1.2
        ctx.moveTo(points[0], hookY)
        for (var p = 1; p < points.length; p++) {
          var a = points[p - 1], b = points[p]
          var droop = 2 * sag * Math.min(1, (b - a) / Math.max(1, win.spacing))
          ctx.quadraticCurveTo((a + b) / 2, hookY + droop, b, hookY)
        }
        ctx.stroke()

        // The bulbs: a soft halo, a socket, the glass, and a glint.
        for (var k = 0; k < s.hooks.length; k++) {
          var x = s.hooks[k]
          var c = colors[Lights.colorIndex(x, win.spacing, colors.length)]
          var cy = hookY + capH + bulbH / 2

          var glow = ctx.createRadialGradient(x, cy, 0, x, cy, glowR)
          glow.addColorStop(0, Lights.rgba(c, 0.55))
          glow.addColorStop(0.45, Lights.rgba(c, 0.18))
          glow.addColorStop(1, Lights.rgba(c, 0))
          ctx.fillStyle = glow
          ctx.fillRect(x - glowR, cy - glowR, glowR * 2, glowR * 2)

          ctx.fillStyle = "#3d423e"
          ctx.fillRect(x - bulbW * 0.36, hookY, bulbW * 0.72, capH)

          ctx.beginPath()
          ctx.fillStyle = c
          ctx.ellipse(x - bulbW / 2, hookY + capH - 0.5, bulbW, bulbH)
          ctx.fill()

          ctx.beginPath()
          ctx.fillStyle = "rgba(255,255,255,0.55)"
          ctx.ellipse(x - bulbW * 0.3, hookY + capH + bulbH * 0.18, bulbW * 0.28, bulbH * 0.3)
          ctx.fill()
        }
      }
    }
  }

  AdventCandles {
    visible: win.candlesX >= 0
    unit: win.candlesUnit
    lit: win.candlesLit
    height: parent.height
    x: win.candlesX - width / 2
    width: implicitWidth
  }
}
