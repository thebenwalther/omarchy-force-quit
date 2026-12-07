#!/bin/bash

# Binds Super+Alt+Esc to the Force Quit panel, like Cmd+Option+Esc on macOS.
# Adds a marked block to ~/.config/hypr/bindings.lua once; running it again
# changes nothing. --remove takes the block back out.

set -euo pipefail

BINDINGS="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/bindings.lua"
BEGIN="-- BEGIN omarchy-force-quit"
END="-- END omarchy-force-quit"

[[ -f $BINDINGS ]] || { echo "install-keybinding: $BINDINGS not found" >&2; exit 1; }

staged=""
cleanup() {
  if [[ -n ${staged:-} ]]; then
    rm -f -- "$staged"
  fi
}
trap cleanup EXIT

resolve_target() {
  if [[ -L $BINDINGS ]]; then
    realpath -- "$BINDINGS"
  else
    printf '%s\n' "$BINDINGS"
  fi
}

stage_for() {
  local target="$1"
  local tmp
  tmp=$(mktemp "$(dirname -- "$target")/.bindings.lua.tmp.XXXXXX")
  chmod --reference="$target" "$tmp"
  printf '%s\n' "$tmp"
}

check_markers() {
  awk -v b="$BEGIN" -v e="$END" '
    $0 == b { bc++; if (!bl) bl = NR }
    $0 == e { ec++; el = NR }
    END {
      if (bc == 0 && ec == 0) exit 0
      if (bc == 1 && ec == 1 && bl < el) exit 10
      printf "install-keybinding: malformed marker block (begin=%d, end=%d)\n", bc, ec > "/dev/stderr"
      exit 2
    }
  ' "$1"
}

reload() {
  command -v hyprctl >/dev/null || return 0
  hyprctl reload >/dev/null
  hyprctl configerrors
}

case "${1:-}" in
"")
  # Any existing toggle binding counts, so a hand-added one is not doubled.
  if grep -qF "thebenwalther.force-quit toggle" "$BINDINGS"; then
    echo "Force Quit is already bound in $BINDINGS"
    exit 0
  fi
  marker_rc=0
  check_markers "$BINDINGS" || marker_rc=$?
  if (( marker_rc != 0 )); then
    echo "install-keybinding: found existing marker lines in $BINDINGS; clean them up before installing" >&2
    exit 1
  fi
  target=$(resolve_target)
  staged=$(stage_for "$target")
  cat "$target" >"$staged"
  cat >>"$staged" <<EOF

$BEGIN
o.bind("SUPER + ALT + ESCAPE", "Force quit apps", "omarchy-shell thebenwalther.force-quit toggle")
$END
EOF
  cp -p -- "$target" "$BINDINGS.bak.$(date +%s)"
  mv -- "$staged" "$target"
  staged=""
  echo "Bound Super+Alt+Esc to Force Quit in $BINDINGS"
  reload
  ;;
--remove)
  marker_rc=0
  check_markers "$BINDINGS" || marker_rc=$?
  if (( marker_rc == 0 )); then
    echo "No Force Quit block in $BINDINGS"
    exit 0
  elif (( marker_rc != 10 )); then
    exit 1
  fi
  target=$(resolve_target)
  staged=$(stage_for "$target")
  # Drop the block and the blank line added before it; stage first and
  # replace the target only after the rewrite succeeds.
  awk -v b="$BEGIN" -v e="$END" '
    skip {
      if ($0 == e) { skip = 0; seen_e++ }
      next
    }
    $0 == b { seen_b++; skip = 1; blank = 0; next }
    blank { print ""; blank = 0 }
    $0 == "" { blank = 1; next }
    { print }
    END {
      if (blank) print ""
      if (seen_b != 1 || seen_e != 1 || skip) exit 1
    }
  ' "$target" >"$staged"
  cp -p -- "$target" "$BINDINGS.bak.$(date +%s)"
  mv -- "$staged" "$target"
  staged=""
  echo "Removed the Force Quit binding from $BINDINGS"
  reload
  ;;
*)
  echo "Usage: install-keybinding.sh [--remove]" >&2
  exit 1
  ;;
esac
