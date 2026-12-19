# Archipelago

**Floating islands for the Omarchy bar.**

Archipelago turns Omarchy's bar into floating, glassy islands that follow your
theme, glide as widgets come and go, and slowly fill up as your machine
works.

Archipelago is inspired by [SketchyBar](https://github.com/FelixKratz/SketchyBar):
widgets float as islands and pills instead of sitting on a flat strip. But
it isn't a new bar. Archipelago **extends the bar Omarchy ships**, so every
built-in widget, panel, gesture and drag-to-reorder keeps working, and
Omarchy updates keep coming through.

![Archipelago cycling through its looks](docs/media/demo.gif)

![Archipelago on the desktop](docs/media/hero.png)

## Install

```sh
omarchy plugin add https://github.com/atomosdovini/omarchy-archipelago --enable --yes
```

Installing takes a few seconds and needs nothing extra. The `archipelago` command
is optional. To put it on your PATH:

```sh
ln -s ~/.config/omarchy/plugins/io.github.atomosdovini.archipelago/bin/archipelago ~/.local/bin/archipelago
```

Requires Omarchy 4.5 or newer (the Quickshell bar).

## Looks

| | |
|---|---|
| **islands** (default): one island per section | ![](docs/media/preset-islands.png) |
| **capsule**: one floating capsule | ![](docs/media/preset-capsule.png) |
| **beads**: every widget its own pill | ![](docs/media/preset-beads.png) |
| **notch**: the center hangs from the edge | ![](docs/media/preset-notch.png) |
| **hairline**: outlines only | ![](docs/media/preset-hairline.png) |

```sh
archipelago preset beads     # switch
archipelago next             # cycle
archipelago list
```

Colors come from your Omarchy theme, light or dark:

![Archipelago on Tokyo Night, Catppuccin, Gruvbox, Rose Pine and Catppuccin Latte](docs/media/themes.png)

**Double-click the bar** as usual to
cycle its background, which now switches the islands' material: outline,
frosted glass (Hyprland blurs only behind the islands) or solid.

## Tide

Archipelago's signature feature: **islands fill up with your machine.** When
idle you can't see the tide. Start a build and the right island fills
from the bottom with a bright waterline. Its color moves from the theme
accent to warning to urgent as load climbs.

```sh
archipelago tide cpu right        # default
archipelago tide memory left
archipelago tide temp center
archipelago tide none right
```

## Pulse

Pulse is an optional sparkline for the bar. It graphs CPU, memory or
temperature, shows all three on hover, opens btop on left click and changes
the graph on right click. Pulse is a standard Omarchy custom module, so it
also works on the stock bar.

```sh
archipelago pulse on
archipelago pulse off
```

## The details

- Islands **glide** to their new size when a widget appears, the tray
  opens or you drag widgets around.
- On start, the islands **rise in** one after another.
- An island's edge **brightens** under the pointer and **takes the
  accent** while one of its panels is open.
- Spacing is the same on every side of every island.
- Archipelago works on bars at the top, bottom, left or right, on every monitor,
  and around laptop notches.
- When Omarchy's reduced-motion setting is on (`omarchy toggle
  animations`), the animations stop.

## Tuning

Each look is tuned as a whole, but any value can be overridden:

```sh
archipelago gap 6              # clearance around islands, 0–16
archipelago radius theme       # pill · theme (Hyprland rounding) · px
archipelago motion off
archipelago reset              # drop overrides
archipelago status
```

All settings live under one key in `~/.config/omarchy/shell.json`:

```json
"bar": {
  "id": "io.github.atomosdovini.archipelago",
  "archipelago": { "preset": "islands", "gap": 4, "tide": { "right": "cpu", "left": "memory" } }
}
```

Other keys you can set: `pad`, `inset` (capsule), `opaque` / `glassy` /
`clear` (island fill alpha for each background), `border`, `sheen`.

## Uninstall

```sh
archipelago uninstall
```

This brings back the stock bar, removes `bar.archipelago` and the Pulse entry
from `shell.json`, and deletes the plugin. Nothing else is touched. To do
it without the CLI:

```sh
omarchy bar reset && omarchy plugin remove io.github.atomosdovini.archipelago
```

## How it works

Archipelago's `Bar.qml` *subclasses* Omarchy's own `Bar.qml`. It adds two things:

1. **A thicker strip.** It overrides `thicknessFor()` so the bar gets
   `gap` px of room on each side. Popups, toasts and window gaps all clear
   the new size, because they read it from the bar.
2. **An island layer under each screen's widgets.** The layer reads the
   bar's `moduleSlots`, which record where the stock bar actually laid out
   each widget, and draws islands around them. Recomputation is driven by
   Qt geometry signals, not polling.

**Safety:** if Archipelago fails to load, Omarchy falls back to its own bar
automatically. If a future Omarchy changes the bar so much that Archipelago
can't find its widgets, the islands disappear and the bar keeps working.

**Performance:** the islands are plain scene-graph rectangles, with no
shaders or offscreen layers. Tide readings come from `/proc` every 2 s,
and only while a tide is visible.

See [docs/PLAN.md](docs/PLAN.md) for the research and design notes.

## Contributing

A new look is one object in [`archipelago/Presets.js`](archipelago/Presets.js) and one
row in the table above. See [CONTRIBUTING.md](CONTRIBUTING.md).

## Credits

Inspired by [SketchyBar](https://github.com/FelixKratz/SketchyBar) by
Felix Kratz. Screenshots use wallpapers that ship with Omarchy's stock
themes.

## License

MIT
