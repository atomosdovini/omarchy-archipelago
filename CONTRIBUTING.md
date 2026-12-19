# Contributing to Atoll

Thanks for helping. Atoll stays small on purpose: it **extends** Omarchy's
bar instead of replacing it, so most contributions are a look, a tide
metric, or polish.

## Develop

```sh
git clone https://github.com/atomosdovini/omarchy-atoll
cd omarchy-atoll
./scripts/dev-sync          # copy into ~/.config/omarchy/plugins and rescan
atoll enable                # or: omarchy bar use io.github.atomosdovini.atoll
omarchy-restart-shell       # QML types are cached; restart to see QML edits
journalctl -t omarchy-shell -f | grep -i atoll
```

If Atoll fails to load, Omarchy falls back to the stock bar and logs
`bar option io.github.atomosdovini.atoll failed to load`. The lines above
that message say why.

## Add a look

1. Add an entry to `presets` in `atoll/Presets.js` and to `order`.
2. Add it to `PRESETS` and the `list` text in `bin/atoll`.
3. Add a screenshot strip to `docs/media/preset-<name>.png` and a row in
   the README table.

A look should hold up on light and dark themes, with the bar clear, glassy
and opaque, and on a vertical bar.

## Rules of thumb

- Never copy code from Omarchy's `Bar.qml` into Atoll. Subclass it or read
  its state.
- Anything that animates goes through `Style.duration()`, so reduced
  motion turns it off.
- No polling timers for layout. React to signals.
- Colors come from `Commons.Color`. Never hard-code a palette.
- Validate the plugin before opening a PR: `omarchy plugin validate .`
