#!/usr/bin/env bash
# Runs spacer.sh against a throwaway shell.json and checks each change.
set -uo pipefail

here=$(cd "$(dirname "$0")/.." && pwd)
script="$here/spacer.sh"
home=$(mktemp -d)
trap 'rm -rf "$home"' EXIT
config="$home/.config/omarchy/shell.json"
mkdir -p "$(dirname "$config")"

failures=0
check() { # name expected actual
  if [[ $2 == "$3" ]]; then echo "ok   $1"; else echo "FAIL $1"; echo "  expected: $2"; echo "  actual:   $3"; failures=$((failures + 1)); fi
}
run() { HOME="$home" XDG_RUNTIME_DIR="$home" bash "$script" "$@" 2>/dev/null; }
holds() { if "$@"; then echo 0; else echo 1; fi; }
leftovers() { if compgen -G "$1/shell.json.*" >/dev/null; then echo 0; else echo 1; fi; }
# Literal $(...) in single quotes is the point: it must reach spacer.sh unexpanded.
# shellcheck disable=SC2016
hostile='$(touch pwned)'

right() { jq -c '[.bar.layout.right[] | {id, width}]' "$config"; }
key_at() { jq -r ".bar.layout.right[$1].key" "$config"; }

printf '%s\n' '{"bar":{"layout":{"left":[],"right":[{"id":"omarchy.tray"},{"id":"lacuna.spacer"},{"id":"omarchy.power"}]}},"other":1}' > "$config"
chmod 600 "$config"

run - width 33
check "width rounds to a step of 5" '[{"id":"omarchy.tray","width":null},{"id":"lacuna.spacer","width":30},{"id":"omarchy.power","width":null}]' "$(right)"
first=$(key_at 1)
check "a spacer without a key gets one" 0 "$(holds grep -Eqx '[a-z0-9]+' <<<"$first")"

run "$first" width 99
check "width is capped at 50" 50 "$(jq '.bar.layout.right[1].width' "$config")"
run "$first" width 1
check "width is at least 5" 5 "$(jq '.bar.layout.right[1].width' "$config")"

run "$first" add
check "add puts a spacer right after, at the same width" \
  '[{"id":"omarchy.tray","width":null},{"id":"lacuna.spacer","width":5},{"id":"lacuna.spacer","width":5},{"id":"omarchy.power","width":null}]' "$(right)"
second=$(key_at 2)
check "the new spacer has its own key" 0 "$(holds grep -Eqx '[a-z0-9]+' <<<"$second")"
check "and it differs from the first" 1 "$(holds test "$second" = "$first")"

run "$second" width 45
check "each spacer keeps its own width" "5 45" "$(jq -r '[.bar.layout.right[1,2].width] | join(" ")' "$config")"

run "$first" divider slashes
check "divider is saved on that spacer only" "slashes null" "$(jq -r '[.bar.layout.right[1,2].divider] | map(tostring) | join(" ")' "$config")"
run "$first" divider nope; check "an unknown divider is refused" 1 $?
run "$first" divider "$hostile"; check "a divider with shell characters is refused" 1 $?
run "$first" add
check "add copies the divider" "slashes" "$(jq -r '.bar.layout.right[2].divider' "$config")"
third=$(key_at 2)
run "$third" remove
run "$first" divider none
check "none removes the divider" "false" "$(jq '.bar.layout.right[1] | has("divider")' "$config")"
for d in pipe thick double dot-small dot dots slashes backslashes none; do
  run "$second" divider "$d" || { check "divider $d is accepted" 0 1; }
done
check "every divider name is accepted" "false" "$(jq '.bar.layout.right[2] | has("divider")' "$config")"

run "$first" remove
check "remove takes off only that spacer" "$second" "$(jq -r '[.bar.layout.right[] | select(.id == "lacuna.spacer") | .key] | join(",")' "$config")"

before=$(cat "$config")
run nosuchkey remove; check "an unknown key fails" 1 $?
check "an unknown key leaves the file alone" "$before" "$(cat "$config")"
run "$hostile" add; check "a key with shell characters is refused" 1 $?
run "$second" width abc; check "a width that isn't a number is refused" 1 $?
run "$second" explode; check "an unknown action is refused" 1 $?
check "refused calls leave the file alone" "$before" "$(cat "$config")"
check "other settings survive" 1 "$(jq '.other' "$config")"
check "file permissions survive" 600 "$(stat -c %a "$config")"
check "no temp files are left behind" 1 "$(leftovers "$(dirname "$config")")"

count_spacers() { jq '[.bar.layout.right[] | select(.id == "lacuna.spacer")] | length' "$config"; }

start=$(count_spacers)
pids=()
for _ in 1 2 3 4 5 6 7 8 9 10; do run "$second" add & pids+=($!); done
for pid in "${pids[@]}"; do wait "$pid"; done
check "ten adds at once all land" $((start + 10)) "$(count_spacers)"

# A fake jq that, right after its first call has read shell.json, changes it
# the way the shell or omarchy-bar would while spacer.sh is mid-edit.
fakebin="$home/fakebin"
mkdir -p "$fakebin"
real_jq=$(command -v jq)
cat > "$fakebin/jq" <<EOF
#!/usr/bin/env bash
[[ -e "$home/raced" ]] && exec "$real_jq" "\$@"
touch "$home/raced"
"$real_jq" "\$@"
status=\$?
"$real_jq" '.other = 2' "$config" > "$home/raced.json" && cat "$home/raced.json" > "$config"
exit \$status
EOF
chmod +x "$fakebin/jq"
start=$(count_spacers)
HOME="$home" XDG_RUNTIME_DIR="$home" PATH="$fakebin:$PATH" bash "$script" "$second" add 2>/dev/null
check "a change made during an edit is kept" 2 "$(jq '.other' "$config")"
check "and the edit is still made" $((start + 1)) "$(count_spacers)"

dotfiles="$home/dotfiles"
mkdir -p "$dotfiles"
mv "$config" "$dotfiles/shell.json"
ln -s "$dotfiles/shell.json" "$config"
run "$second" width 25
check "a symlinked shell.json stays a symlink" 0 "$(holds test -L "$config")"
check "and the file it points to is edited" 25 \
  "$(jq --arg k "$second" '.bar.layout.right[] | select(.key == $k) | .width' "$dotfiles/shell.json")"
check "no temp files are left beside the link" 1 "$(leftovers "$(dirname "$config")")"
check "or beside the file it points to" 1 "$(leftovers "$dotfiles")"

echo
if (( failures > 0 )); then
  echo "$failures failed"
  exit 1
fi
echo "all passed"
