# Changelog

## 0.1.2 — 2026-12-19

- Pulse qualifies its palette as `Commons.Color`, so Qt 6.12's own `Color` type can't shadow it.

## 0.1.1 — 2026-12-19

- Islands drop their signal connections when removed, so uninstalling or unplugging a screen logs no warnings.

## 0.1.0 — 2026-12-18

First release.

- Atoll extends the stock Omarchy bar: every built-in widget, panel and gesture works.
- Looks: atoll, capsule, beads, notch, hairline (and off).
- Tide: islands fill with CPU, memory or temperature.
- Pulse: optional sparkline widget.
- `atoll` CLI: preset, next, list, tide, gap, radius, motion, reset, pulse, enable, disable, status, uninstall.
