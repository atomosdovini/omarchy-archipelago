# Archipelago — research, design and plan

*Written 2026-12-18 against Omarchy 4.6.1, Quickshell 0.3.2, Hyprland 0.56.2.*

## 1. Research findings: how Omarchy's bar works

**Omarchy 4.x is no longer Waybar.** The desktop runs in one long-lived
Quickshell process (`quickshell -n -p $OMARCHY_PATH/shell`). Its bar,
panels, overlays, menus and services are all *plugins* hosted by
`shell/shell.qml`.

| Piece | Where | What matters for us |
|---|---|---|
| Plugin manifest | `manifest.json` (`schemaVersion: 1`, `kinds`, `entryPoints`) | Kinds: `bar`, `bar-widget`, `panel`, `overlay`, `menu`, `service` |
| User plugins | `~/.config/omarchy/plugins/<id>/` | `omarchy plugin add <git> --enable` clones, validates, enables |
| Config | `~/.config/omarchy/shell.json`, `bar:` subtree | Arbitrary extra keys under `bar` pass through to a bar plugin |
| Theme tokens | `theme/shell.toml` → `Commons.Color`, `Commons.Style` | `bar.background/text/active`, `accent`, `warning`, `urgent`, sizes, Hyprland rounding |
| Bar engine | `shell/plugins/bar/Bar.qml` (3.5k lines) | Built to run both as the built-in bar and as a third-party full bar |
| Full-bar selection | `bar.id` in shell.json | `omarchy bar use <id>` / `omarchy bar reset` |
| Safety | `pluginBarLoader` in shell.qml | A bar plugin that fails to load falls back to `omarchy.bar` automatically |
| Widget catalogue | `barWidgetRegistry` snapshot | A full bar can render every first-party widget (audio, network, clock, media, agents…) |
| Glass | `default/hypr/toggles/bar-glassy.lua` | Layer blur on `omarchy-bar` with `ignore_alpha = 0.3`: only pixels ≥ 30 % alpha are blurred |

Key discovery: a `kind: "bar"` plugin may **subclass** the system
`Bar.qml` (`import "file:///usr/share/omarchy/shell/plugins/bar" as Stock`).
The subclass inherits every widget, popout, gesture, drag-to-reorder, notch
handling and future fix — and can override `thicknessFor(screen)` and reach
the live `moduleSlots` (where each widget actually sits).

**Community:** the marketplace registry lists ~6,000 plugin sources. Only
two replace the bar, and both are whole shell suites (Lacuna, SHIBUMI)
that bring their own widgets and installers. Nobody offers "the Omarchy bar
you already have, made beautiful".

**Already native — don't rebuild:** calendar + clock (`omarchy.clock`), music
with cover art (`omarchy.media`), network, Bluetooth, audio mixer, power,
weather, **Claude Code / AI agent usage** (`omarchy.agents`), tray,
notifications. Rebuilding these would be worse than what ships and would
rot with every Omarchy update.

## 2. Where to differentiate

The gap is not widgets — Omarchy has excellent ones. The gap is the
**container**: the stock bar is a flat strip (clear, glassy or opaque).
SketchyBar's appeal is items floating as islands, grouped and spaced with
intent. That's the one thing Omarchy can't do today, and it's what shows up
in screenshots.

Second gap: **ambient system state**. There's no CPU/RAM/temp graph on the
bar at all.

Challenged assumptions:

- *"We need many widgets."* No: every widget we write competes with a
  first-party one that Omarchy maintains. Archipelago writes **one** widget
  (Pulse) where a real gap exists, and styles all the rest.
- *"A full custom bar."* Forking 3.5k lines of `Bar.qml` breaks on every
  Omarchy update. Extending it keeps every feature for free.
- *"Lots of configuration."* People screenshot defaults. Curated presets,
  each tuned as a whole, beat a hundred knobs.
- *"GitHub activity, contextual notifications."* GitHub needs a token and a
  network poller in the shell process; notifications already have a
  first-party service and toasts. Both are poor value per line of code
  for an MVP.

## 3. Visual concepts

**A. Islands** (shipped as the default): three floating islands — left,
center, right — each a pill with a 1 px hairline and a soft light on its
top edge. Clearance is identical on every side (`gap`). Islands glide when
widgets come and go, rise in one by one on start, brighten under the
pointer and take the accent while one of their panels is open.

**B. Capsule**: one continuous floating capsule inset from every edge — the
classic "floating bar", for people who like a single object.

**C. Beads**: every widget its own pill, SketchyBar-style. Beads reach into
free space beside them and stop short of neighbours so touching widgets
still read as separate.

**D. Notch**: the center island hangs from the screen edge with inverse
fillets where it meets it (a hardware-notch / dynamic-island silhouette);
the sides float.

**E. Hairline**: outlines only, square or rounded with the theme — a
technical, wireframe look that suits Omarchy's sharper themes.

Every look takes its colors from the active Omarchy theme, and the stock
background cycle (double-click the bar: clear → glassy → opaque) becomes a
material switch for the islands: outline, frosted glass (real Hyprland
blur behind the island only, thanks to `ignore_alpha`), or solid.

## 4. Signature feature: Tide

**The islands fill up with your machine.** An island's surface carries a
tide: its own rounded shape filled from the bottom to the level of a
reading (CPU by default, on the right island), with a bright waterline.
Idle, it's invisible. Compile something and the island visibly fills, its
color moving from accent to warning to urgent.

It's ambient (no numbers to read), costs nothing to look at, is
unmistakable in a screen recording, and fits the name. It's configurable
per island: `archipelago tide memory left`, `archipelago tide temp center`.

Implementation is deliberately cheap: a second `Rectangle` with the
island's radius and a vertical gradient whose stops sit at the level — no
canvas, no shader, no clipping masks.

## 5. Technical architecture

```
Bar.qml                  Stock.Bar subclass (the plugin's "bar" entry)
├── thicknessFor()       override: stock thickness + 2 × gap, notch-aware
├── metrics: Metrics     /proc + /sys sampler, on only while a tide shows
└── per screen strip ──► IslandLayer (z −1 under the stock widgets)
                          ├── reads moduleSlots → rects per group/slot
                          ├── event-driven recompute (slot + ancestor
                          │   geometry signals, coalesced per tick)
                          └── ListModel keyed by island → Island delegates
archipelago/Island.qml         surface + sheen, fused-edge fillets, tide, hairline
archipelago/Presets.js         looks + resolve(config) with range checks
widgets/Pulse.qml        optional custom QML module: sparkline + tooltip
bin/archipelago                CLI; writes shell.json via Omarchy's own
                         omarchy-shell-config `commit` (atomic, normalized)
```

Design rules:

- **Never fork.** All behaviour comes from the system bar; Archipelago only adds a
  layer under it and moves the two side sections in by a few pixels.
- **Degrade, don't break.** If Archipelago can't find slots, there are simply no
  islands. If the plugin fails to load, Omarchy falls back to its own bar.
- **One config home.** `bar.archipelago` in shell.json; the CLI is sugar.

## 6. MVP scope (this release, 0.1.0)

- Full-bar plugin extending the stock bar; all built-in widgets work.
- Five looks + `off`; theme-adaptive; works top/bottom/left/right; multi-monitor.
- Tide on any island (cpu / memory / temp).
- Glide, staggered arrival, hover and lit-panel states; respects
  Omarchy's reduced-motion setting and `archipelago motion off`.
- Pulse sparkline widget (cpu / memory / temp, tooltip, opens btop).
- `archipelago` CLI: preset, next, list, tide, gap, radius, motion, reset,
  pulse, enable, disable, status, uninstall.
- README with screenshots and GIF.

Out of scope for 0.1: per-island hover popovers of our own, GitHub, a
settings UI, morphing center island.

## 7. Installation and integration

- Install: `omarchy plugin add https://github.com/atomosdovini/omarchy-archipelago --enable --yes`
  (native clone + validation + `bar use`, one command, seconds).
- Optional CLI on PATH: `ln -s ~/.config/omarchy/plugins/io.github.atomosdovini.archipelago/bin/archipelago ~/.local/bin/archipelago`.
- Uninstall: `archipelago uninstall` — or natively `omarchy bar reset && omarchy plugin remove io.github.atomosdovini.archipelago`.
- Non-destructive: Archipelago writes only `bar.id` (via Omarchy), `bar.archipelago`,
  and, only if asked, one `archipelago-pulse` layout entry. The uninstall removes
  exactly those. Layouts, widget settings and themes are never touched.
- Updates: `omarchy plugin update io.github.atomosdovini.archipelago`.

## 8. Milestones

1. **0.1 Islands** *(done)*: presets, tide, Pulse, CLI, docs.
2. **0.2 Polish**: per-look shadows where the strip has room; vertical-bar
   tuning; a `theme` look that reads per-theme hints from `shell.toml`
   (e.g. `[archipelago] preset = "notch"`), so theme authors can ship an Archipelago look.
3. **0.3 Morph**: the center island grows contextual content (now playing
   with art tint, screen-recording timer, agent run in progress) using
   the first-party media / indicator / agents services the full-bar API
   already exposes.
4. **0.4 Popovers**: hover an island for a compact overview card
   (system: cores, memory, temps, top process).
5. **1.0**: marketplace verification, screenshots per stock theme, tests
   for `Presets.resolve` and the island geometry.

## 9. Performance and compatibility

- No timers polling the layout: geometry is recomputed from Qt change
  signals, coalesced with `Qt.callLater`, plus a 1.5 s safety pass.
- Islands are plain `Rectangle`s (GPU scene graph, no canvas, no shaders,
  no layers). Only notch fillets use a tiny `Canvas`, repainted on color change.
- Metrics read `/proc/stat`, `/proc/meminfo` and one thermal file with
  `FileView` every 2 s, and stop entirely when no tide is shown, the bar is
  hidden or the session is locked. No processes are spawned after one
  startup sensor probe.
- Animations go through `Style.duration()`, so `omarchy toggle animations`
  (reduced motion) turns them off.
- Compatibility risk: Archipelago imports the system bar by absolute path
  (`/usr/share/omarchy`, the packaged location) and relies on
  `moduleSlots`, `thicknessFor`, `displayCutouts`, `panelModeFor`. If a
  future Omarchy renames these, the host falls back to the stock bar —
  users lose the looks, never the bar.

## 10. Release and showcase

- **Ship the GIF first.** A 6-second loop of the looks cycling is the whole
  pitch; it goes at the top of the README and in every post.
- Screenshots on 3–4 *stock* Omarchy themes (Tokyo Night, Catppuccin,
  Gruvbox, Rose Pine) to prove theme adaptation — one image, side by side.
- Marketplace: submit via the "Plugin verification" form with the 40-char
  commit SHA; keep `main` on the verified commit, release from tags.
- Post in the Omarchy Discord `#showcase` and r/omarchy with the GIF and the
  one-line install; tag it "extends the stock bar — every widget still works".
- Invite theme authors to add an Archipelago look to their theme (milestone 2):
  every theme that ships one advertises Archipelago.
- Keep the contribution path tiny: a new look is one object in
  `Presets.js` and one line in the README table.
