# Spacer

An Omarchy bar plugin that is just an empty gap. Use it to push widgets apart
or group them.

Right-click the gap for a small card:

- **Width**: a slider with ten steps, 5 to 50 pixels in steps of 5. The gap
  follows the slider as you drag and is saved when you let go.
- **Add another**: puts a new spacer right next to this one, at the same
  width. Each spacer keeps its own width.
- **Remove this spacer**: takes it off the bar. Dragging it off the bar works
  too.

The gap is invisible except for a faint mark while you point at it, so you can
find it again.

## Install

```bash
omarchy plugin add https://github.com/Lacuna-Research/spacer --enable
```

The first spacer goes on the right of the bar, 20 pixels wide. Drag it wherever
you want it.

## How it works

Every spacer is an entry with the id `lacuna.spacer` in the bar layout in
`~/.config/omarchy/shell.json`, with its own `width` and a `key` that tells it
apart from the others:

```json
{ "id": "lacuna.spacer", "key": "s6b15ec600800", "width": 25 }
```

The card's actions run `spacer.sh`, which changes only that spacer's entry with
`jq` and writes the file in one step; the bar picks up the change. The script
refuses a key or width it doesn't expect, and leaves the file untouched if it
can't find the spacer. A spacer put on the bar by hand has no key yet; it gets
one the first time it's changed.

Tests for the script, run against a copy of the config:

```bash
bash tests/spacer.test.sh
```

## Requirements

`jq`, which Omarchy ships.
