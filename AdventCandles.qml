import QtQuick

// Four slim Advent candles for the lights strip, `lit` of them burning. The
// flames waver gently in small steps a few times a second rather than
// animating every frame, so the strip stays cheap to draw.
Item {
  id: candles

  property int lit: 0
  // One unit is a pixel on a 26 px bar; everything scales with the strip.
  property real unit: 1

  // Where the candles stand, level with the bottom of the bulbs.
  readonly property real baseY: height * 0.72
  readonly property real candleW: Math.max(2, 3 * unit)
  readonly property real candleH: 8 * unit
  property int phase: 0

  implicitWidth: Math.round(28 * unit)

  // A stable pseudo-random value in [0, 1) for a flame and a step.
  function noise(n) {
    var v = Math.sin(n * 12.9898) * 43758.5453
    return v - Math.floor(v)
  }

  Timer {
    interval: 260
    repeat: true
    running: candles.visible && candles.lit > 0
    onTriggered: candles.phase = (candles.phase + 1) % 100000
  }

  Repeater {
    model: 4

    Item {
      id: candle
      required property int index
      readonly property bool burning: index < candles.lit
      // Candles lit in earlier weeks have burned down a little.
      readonly property real burnedWeeks: burning ? candles.lit - index - 1 : 0

      width: candles.candleW
      height: candles.candleH * (1 - 0.13 * burnedWeeks)
      x: candles.width / 2 + (index - 1.5) * 6.5 * candles.unit - width / 2
      y: candles.baseY - height

      Rectangle {
        anchors.fill: parent
        radius: Math.min(width, height) * 0.3
        color: candle.burning ? "#d8333f" : "#a52a37"
      }

      Rectangle {
        // The wick.
        x: (parent.width - width) / 2
        y: -height
        width: Math.max(1, 0.8 * candles.unit)
        height: 1.5 * candles.unit
        color: "#2a1a10"
      }

      Item {
        id: flame
        readonly property real flick: 0.93 + 0.1 * candles.noise(candles.phase + candle.index * 7.31)
        readonly property real sway: (candles.noise(candles.phase * 1.7 + candle.index * 3.17) - 0.5) * 5

        visible: candle.burning
        width: 4 * candles.unit
        height: 7 * candles.unit
        x: (candle.width - width) / 2
        y: -height - 1 * candles.unit

        Rectangle {
          // A soft warm glow.
          width: 12 * candles.unit
          height: width
          radius: width / 2
          x: (flame.width - width) / 2
          y: flame.height * 0.65 - height / 2
          color: "#ffb347"
          opacity: 0.14 + 0.05 * (flame.flick - 0.93) / 0.1
        }

        Canvas {
          anchors.fill: parent
          onPaint: {
            var ctx = getContext("2d")
            ctx.reset()
            var w = width, h = height
            var g = ctx.createRadialGradient(w / 2, h * 0.72, 0, w / 2, h * 0.65, h * 0.6)
            g.addColorStop(0, "#fffbe0")
            g.addColorStop(0.35, "#ffd85a")
            g.addColorStop(1, "#ff8a1f")
            ctx.fillStyle = g
            ctx.beginPath()
            ctx.moveTo(w / 2, 0)
            ctx.bezierCurveTo(w * 0.62, h * 0.35, w, h * 0.55, w, h * 0.74)
            ctx.bezierCurveTo(w, h * 0.92, w * 0.75, h, w / 2, h)
            ctx.bezierCurveTo(w * 0.25, h, 0, h * 0.92, 0, h * 0.74)
            ctx.bezierCurveTo(0, h * 0.55, w * 0.38, h * 0.35, w / 2, 0)
            ctx.fill()
          }
        }

        transform: [
          Scale {
            origin.x: flame.width / 2
            origin.y: flame.height
            yScale: flame.flick
            xScale: 1 + (1 - flame.flick) * 0.4
          },
          Rotation {
            origin.x: flame.width / 2
            origin.y: flame.height
            angle: flame.sway
          }
        ]
      }
    }
  }
}
