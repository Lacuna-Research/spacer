# Roadmap

Open items for Spacer, as of 1.1.0.

## Test on a vertical bar

The widget has a vertical layout (the gap runs down the bar and the divider turns on
its side), but it has only run on a horizontal bar at the top. Move the bar with
`omarchy bar position left`, then check that:

- the width slider changes the gap's height,
- each divider is centered and turned, and a wide one (`//`, `\\`) lengthens the gap
  instead of overlapping the next widget,
- the right-click card opens beside the bar.

Put the bar back with `omarchy bar position top`.

## Translations

The plugin follows Omarchy's language setting, but `i18n/` has only `en.json`: six
short strings (`title`, `width`, `divider`, `none`, `add`, `remove`). Add a catalog per
language, named by Omarchy's language codes (`$OMARCHY_PATH/default/i18n/locales.json`
lists all 50), starting with the most used. Keep `%1` in `width`, and leave the
divider marks themselves untranslated.

## Hot reload doesn't pick up edits

Not a Spacer bug, but it shows up while working on it. Saving a file in the plugin
folder makes the shell log `Local plugin changed: lacuna.spacer`, yet the bar keeps
running the old code until `omarchy-restart-shell`. Seen twice on 2026-12-07. If it
happens again, check whether it's already known and report it to Omarchy
(omacom/omarchy). Until then, restart the shell after editing the plugin, before
deciding a change didn't work.
