.pragma library

// Pure helpers for the Christmas lights: where the empty stretches of the bar
// are, where bulbs hang in them, and which colour each bulb gets. Kept free of
// QML so they can be tested with plain node.

var PALETTES = {
  classic: ["#ff3b3b", "#ffd23f", "#3ddc5a", "#3b8bff", "#ff7a1a", "#d65bff"],
  warm: ["#ffd9a0", "#ffc46b", "#ffe6c2", "#ffb85c"]
}

function palette(name) {
  return PALETTES[String(name)] || PALETTES.classic
}

// rects: [{x, width}] of everything drawn on the bar, in bar coordinates.
// Returns the empty stretches between them, [{start, end}], each pulled back
// by `pad` from its neighbours and at least `minLength` long.
function gaps(rects, barWidth, pad, minLength) {
  var spans = []
  for (var i = 0; i < rects.length; i++) {
    var r = rects[i]
    if (!r || !(r.width > 0)) continue
    spans.push({ start: Math.max(0, r.x), end: Math.min(barWidth, r.x + r.width) })
  }
  spans.sort(function(a, b) { return a.start - b.start })

  var merged = []
  for (var j = 0; j < spans.length; j++) {
    var s = spans[j]
    if (s.end <= s.start) continue
    var last = merged.length ? merged[merged.length - 1] : null
    if (last && s.start <= last.end) last.end = Math.max(last.end, s.end)
    else merged.push({ start: s.start, end: s.end })
  }

  var out = []
  var cursor = 0
  for (var k = 0; k <= merged.length; k++) {
    var stop = k < merged.length ? merged[k].start : barWidth
    var start = cursor + (k === 0 ? pad / 2 : pad)
    var end = stop - (k === merged.length ? pad / 2 : pad)
    if (end - start >= minLength) out.push({ start: start, end: end })
    if (k < merged.length) cursor = merged[k].end
  }
  return out
}

// Bulbs sit on a fixed grid across the whole bar, so they stay put and keep
// their colours when a neighbouring widget (say the clock) changes width.
function strands(gapList, spacing) {
  var step = Math.max(4, spacing)
  var out = []
  for (var i = 0; i < gapList.length; i++) {
    var g = gapList[i]
    var hooks = []
    for (var x = Math.ceil(g.start / step) * step; x <= g.end; x += step) hooks.push(x)
    if (hooks.length) out.push({ start: g.start, end: g.end, hooks: hooks })
  }
  return out
}

function colorIndex(x, spacing, count) {
  var n = Math.round(x / Math.max(1, spacing))
  return ((n % count) + count) % count
}

// "#rrggbb" plus an alpha, as a canvas colour string.
function rgba(hex, alpha) {
  var h = String(hex).replace("#", "")
  var r = parseInt(h.substr(0, 2), 16), g = parseInt(h.substr(2, 2), 16), b = parseInt(h.substr(4, 2), 16)
  return "rgba(" + r + "," + g + "," + b + "," + alpha + ")"
}

// A compact key of the layout, to skip repaints when nothing moved.
function signature(strandList, width, height) {
  var parts = [Math.round(width), Math.round(height)]
  for (var i = 0; i < strandList.length; i++) {
    var s = strandList[i]
    parts.push(Math.round(s.start) + "-" + Math.round(s.end))
  }
  return parts.join("|")
}

// How many Advent candles burn on `date`: one more each Advent Sunday, all
// four from the fourth Sunday (the last one on or before 24 December) until
// Epiphany, none outside that season.
function candlesLit(date) {
  var d = new Date(date.getFullYear(), date.getMonth(), date.getDate())
  if (d.getMonth() === 0) return d.getDate() <= 6 ? 4 : 0
  var y = d.getFullYear()
  var eve = new Date(y, 11, 24)
  var fourth = 24 - eve.getDay()
  var lit = 0
  for (var n = 1; n <= 4; n++)
    if (new Date(y, 11, fourth - (4 - n) * 7) <= d) lit = n
  return lit
}
