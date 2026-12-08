# Christmas Lights (`rejman.xmas-lights`)

A string of steadily glowing Christmas lights that hangs in the empty stretches
of the Omarchy bar, skipping over every widget. Click the tree icon to switch
them on or off.

## Install

```bash
omarchy plugin add https://github.com/MyonicS/omarchy-xmas-lights --enable
```

## How it works

- The lights are a separate click-through layer over the bar (`rejman-xmas-lights`),
  so they never take clicks. They hide under fullscreen windows.
- Every 1.5 s the widget re-measures where the bar's widgets are, and the strip repaints only when a gap
  moves. Bulbs sit on a fixed grid, so they keep their place and colour when
  the clock changes width.
- On/off is stored in `$XDG_STATE_HOME/omarchy/xmas-lights` (`on`/`off`), shared
  by all monitors. `echo off > ~/.local/state/omarchy/xmas-lights` works too.

Settings (in this widget's `shell.json` entry):

| key       | default   | meaning                          |
|-----------|-----------|----------------------------------|
| `palette` | `classic` | `classic` multicolour or `warm` white |
| `spacing` | `26`      | pixels between bulbs (14–80)     |
| `advent`  | `false`   | four Advent candles at the end of the lights |

With `advent` on, four small candles stand at the right end of the rightmost
run of lights. One more burns each Advent Sunday (all four from the fourth
Sunday until Epiphany, none outside Advent), and they switch on and off with
the lights.

Horizontal bars only (top or bottom).

Editing: changes don't reliably hot-reload (the shell caches this plugin's
files). After editing any of them, run `omarchy restart shell`.
