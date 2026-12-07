#!/usr/bin/env bash
# Edits one lacuna.spacer entry in shell.json; the shell reloads on change.
#   spacer.sh <key> width <5..50>   set this spacer's width
#   spacer.sh <key> divider <name>  set the mark drawn in the gap: none, pipe,
#                                   thick, double, dot-small, dot, dots,
#                                   slashes or backslashes
#   spacer.sh <key> add             insert a new spacer right after this one,
#                                   with the same width and divider
#   spacer.sh <key> remove          remove this spacer
# <key> is the instance's "key" setting, or "-" for an entry that has none yet
# (a spacer just put on the bar), which then gets one.
set -euo pipefail

config="${HOME}/.config/omarchy/shell.json"
key="${1:-}" action="${2:-}" value="${3:-}"

[[ $key == "-" || $key =~ ^[a-z0-9]{1,32}$ ]] || { echo "bad key" >&2; exit 1; }
# A shell.json linked from dotfiles is edited where it points, so it stays a
# link, as Omarchy's own commands do.
target=$(readlink -e -- "$config") && [[ -f $target ]] || { echo "no shell.json" >&2; exit 1; }

new_key() { printf 's%x%04x' "$(date +%s)" "$RANDOM"; }

# The filters are jq programs: their $names are jq variables, not shell ones.
# shellcheck disable=SC2016
case "$action" in
  width)
    [[ $value =~ ^[0-9]+$ ]] || { echo "bad width" >&2; exit 1; }
    (( value < 5 )) && value=5; (( value > 50 )) && value=50
    value=$(( value / 5 * 5 ))
    filter='($e | .width = $w | if $k == "-" then .key = $nk else . end) as $n | $s[:$i] + [$n] + $s[$i+1:]' ;;
  divider)
    case "$value" in
      none|pipe|thick|double|dot-small|dot|dots|slashes|backslashes) ;;
      *) echo "bad divider" >&2; exit 1 ;;
    esac
    filter='($e | if $d == "none" then del(.divider) else .divider = $d end
      | if $k == "-" then .key = $nk else . end) as $n | $s[:$i] + [$n] + $s[$i+1:]' ;;
  add)
    filter='($e | if $k == "-" then .key = $nk else . end) as $n
      | ({id: "lacuna.spacer", key: $nk2, width: ($e.width // 20)}
         + (if $e.divider then {divider: $e.divider} else {} end)) as $added
      | $s[:$i] + [$n, $added] + $s[$i+1:]' ;;
  remove)
    filter='$s[:$i] + $s[$i+1:]' ;;
  *) echo "usage: spacer.sh <key> width <n> | divider <name> | add | remove" >&2; exit 1 ;;
esac

# One spacer edit at a time, so two quick clicks can't both start from the
# same file and lose the first change.
exec 9>>"${XDG_RUNTIME_DIR:-${config%/*}}/lacuna-spacer.lock"
flock -w 10 9 || { echo "another spacer edit is still running" >&2; exit 1; }

snapshot="" tmp=""
trap 'rm -f -- "$snapshot" "$tmp"' EXIT
if ! snapshot=$(mktemp "${target}.XXXXXX" 2>/dev/null) || ! tmp=$(mktemp "${target}.XXXXXX" 2>/dev/null); then
  echo "can't write beside $target" >&2
  exit 1
fi

# The shell and omarchy bar also write shell.json. Edit a snapshot, and before
# replacing the file check that it still matches the snapshot; if it changed
# meanwhile, start over from the new contents.
for _ in 1 2 3 4 5; do
  cat -- "$target" > "$snapshot"
  jq --arg k "$key" --arg nk "$(new_key)" --arg nk2 "$(new_key)x" --argjson w "$( [[ $action == width ]] && echo "$value" || echo 0 )" --arg d "$value" "
    def match: .id == \"lacuna.spacer\" and (if \$k == \"-\" then (has(\"key\") | not) else .key == \$k end);
    first(.bar.layout | to_entries[] | .key as \$sec | .value | to_entries[] | select(.value | match)
          | {sec: \$sec, i: .key}) as \$at
    | .bar.layout[\$at.sec] |= (. as \$s | \$at.i as \$i | \$s[\$i] as \$e | $filter)
  " "$snapshot" > "$tmp"
  if [[ ! -s $tmp ]] || ! jq -e .bar.layout "$tmp" >/dev/null; then
    echo "spacer not found" >&2
    exit 1
  fi
  if cmp -s -- "$snapshot" "$target"; then
    chmod --reference="$target" -- "$tmp"
    mv -fT -- "$tmp" "$target"
    exit 0
  fi
done
echo "shell.json kept changing; try again" >&2
exit 1
