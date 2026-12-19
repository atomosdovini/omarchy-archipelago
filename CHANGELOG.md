# Changelog

## 0.2.0 — 2026-12-19

- Renamed from Atoll to **Archipelago**, because another Omarchy plugin already uses the name Atoll. The new plugin ID is `io.github.atomosdovini.archipelago`, the command is `archipelago`, and settings live under `bar.archipelago`.
- The default look is now called `islands`.

## 0.1.2 — 2026-12-19

- Pulse qualifies its palette as `Commons.Color`, so Qt 6.12's own `Color` type can't shadow it.

## 0.1.1 — 2026-12-19

- Islands drop their signal connections when removed, so uninstalling or unplugging a screen logs no warnings.

## 0.1.0 — 2026-12-18

First release.

- Archipelago extends the stock Omarchy bar: every built-in widget, panel and gesture works.
- Looks: archipelago, capsule, beads, notch, hairline (and off).
- Tide: islands fill with CPU, memory or temperature.
- Pulse: optional sparkline widget.
- `archipelago` CLI: preset, next, list, tide, gap, radius, motion, reset, pulse, enable, disable, status, uninstall.
