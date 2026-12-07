# Spacer

An Omarchy bar plugin that is just an empty gap. Use it to push widgets apart
or group them.

Right-click the gap for a small card:

- **Width**: a slider with ten steps, 5 to 50 pixels in steps of 5. The gap
  follows the slider as you drag and is saved when you let go.
- **Divider**: an optional mark drawn in the middle of the gap, in the bar's
  font and a dimmed text color: none, a thin, thick or double pipe (`│ ┃ ║`),
  a small or large dot (`· •`), three dots (`⋮`), `//` or `\\`. A mark wider
  than the gap widens it to fit.
- **Add another**: puts a new spacer right next to this one, with the same
  width and divider. Each spacer keeps its own settings.
- **Remove this spacer**: takes it off the bar. Dragging it off the bar works
  too.

Without a divider the gap is invisible, except for a faint mark while you point
at it so you can find it again.

## Install

```bash
omarchy plugin add https://github.com/Lacuna-Research/spacer --enable
```

The first spacer goes on the right of the bar, 20 pixels wide. Drag it wherever
you want it.

## Removing it

To take one spacer off the bar, right-click it and choose **Remove this
spacer**, or drag it off. To uninstall the plugin, first remove all but one
spacer that way, then run:

```bash
omarchy plugin remove lacuna.spacer
```

This takes the last spacer off the bar and deletes the plugin's folder.

## How it works

Every spacer is an entry with the id `lacuna.spacer` in the bar layout in
`~/.config/omarchy/shell.json`, with its own `width` and a `key` that tells it
apart from the others:

```json
{ "id": "lacuna.spacer", "key": "s6b15ec600800", "width": 25, "divider": "pipe" }
```

`divider` is one of `pipe`, `thick`, `double`, `dot-small`, `dot`, `dots`,
`slashes` or `backslashes`; without it there is no mark.

The card's actions run `spacer.sh`, which changes only that spacer's entry with
`jq` and writes the file in one step; the bar picks up the change. The script
refuses a key or width it doesn't expect, and leaves the file untouched if it
can't find the spacer. A spacer put on the bar by hand has no key yet; it gets
one the first time it's changed.

Spacer edits run one at a time. Before it writes, the script checks that
nothing else, such as the shell or `omarchy bar`, changed `shell.json`
meanwhile; if something did, it makes its change again on top. A `shell.json`
linked from dotfiles stays a link: the script edits the file it points to.

Tests for the script, run against a copy of the config:

```bash
bash tests/spacer.test.sh
```

## Requirements

`jq`, which Omarchy ships.

## Roadmap

Open items, such as checking the layout on a vertical bar and adding
translations, are in [ROADMAP.md](ROADMAP.md).
