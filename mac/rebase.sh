#!/bin/bash
# Keeps derek.dock (the macOS-style dock) in step with Omarchy's stock dock.
#
# Run by ~/.config/omarchy/hooks/post-update.d/derek-dock-rebase after every
# `omarchy update`, and by post-boot.d in case the omarchy package was updated
# some other way. Safe to run by hand at any time; it does nothing when the
# stock dock has not changed.
#
# How: mac/base/ holds the stock dock the clone was last built from. Each
# stock file is 3-way merged (git merge-file) into the clone: Omarchy's
# changes come in, the macOS edits stay. Files the clone never changed are
# simply copied. If a merge conflicts, nothing is touched: the clone is
# disabled, which brings the stock dock back, and a notification says so.

set -uo pipefail

PLUGIN_ID=derek.dock
SOURCE_ID=omarchy.dock
CLONE="$HOME/.config/omarchy/plugins/$PLUGIN_ID"
BASE="$CLONE/mac/base"
STOCK="${OMARCHY_PATH:-/usr/share/omarchy}/shell/plugins/dock"
EDITED=(Dock.qml DockWindow.qml)   # the stock files the clone edits

notify() { omarchy-notification-send -g 󰀻 "$@" >/dev/null 2>&1 || true; }

[[ -d $CLONE && -d $BASE && -d $STOCK ]] || { echo "derek.dock rebase: missing $CLONE, $BASE or $STOCK" >&2; exit 0; }

# Nothing changed upstream since the last build.
if diff -rq "$STOCK" "$BASE" >/dev/null 2>&1; then
  exit 0
fi

stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
cp -a "$CLONE/." "$stage/"

is_edited() { local f; for f in "${EDITED[@]}"; do [[ $1 == "$f" ]] && return 0; done; return 1; }

conflicts=()
while IFS= read -r -d '' path; do
  rel=${path#"$STOCK"/}
  [[ $rel == manifest.json ]] && continue
  mkdir -p "$(dirname "$stage/$rel")"
  if is_edited "$rel" && [[ -f $BASE/$rel ]]; then
    # merge-file writes the merge into its first file and exits with the
    # number of conflicts.
    if ! git merge-file -L clone -L base -L stock "$stage/$rel" "$BASE/$rel" "$path" >/dev/null 2>&1; then
      conflicts+=("$rel")
    fi
  else
    cp -a "$path" "$stage/$rel"
  fi
done < <(find "$STOCK" -type f -print0)

# Stock files that are gone upstream go from the clone too.
while IFS= read -r -d '' path; do
  rel=${path#"$BASE"/}
  [[ -e $STOCK/$rel ]] || rm -f "$stage/$rel"
done < <(find "$BASE" -type f -print0)

if (( ${#conflicts[@]} )); then
  echo "derek.dock rebase: conflicts in ${conflicts[*]}; switching back to the stock dock" >&2
  omarchy-plugin-disable "$PLUGIN_ID" >/dev/null 2>&1 || true
  notify "macOS dock paused" "Omarchy's dock changed in ways the macOS edits can't merge (${conflicts[*]}). The stock dock is back; ask Claude to rebase $CLONE/mac."
  exit 0
fi

# The stock manifest, re-labelled as the clone, so new kinds or entry points
# come along.
jq --arg id "$PLUGIN_ID" --arg source "$SOURCE_ID" '
  .id = $id | .name = "My Dock"
  | .omarchy = ((if (.omarchy | type) == "object" then .omarchy else {} end) + { clonedFrom: $source })
  | del(.omarchy.clonePaths)
' "$STOCK/manifest.json" >"$stage/manifest.json" || { echo "derek.dock rebase: manifest failed" >&2; exit 0; }

# Record the new base, then swap the merged files in.
rm -rf "$stage/mac/base"
cp -a "$STOCK" "$stage/mac/base"
omarchy version >"$stage/mac/base-version" 2>/dev/null || true
for f in "${EDITED[@]}"; do
  diff -u --label "a/$f" --label "b/$f" "$stage/mac/base/$f" "$stage/$f" >"$stage/mac/$f.patch"
done
rm -rf "$CLONE/mac/base"
cp -a "$stage/." "$CLONE/"
while IFS= read -r -d '' path; do
  rel=${path#"$CLONE"/}
  [[ $rel == mac/* || $rel == Mac*.qml ]] && continue
  [[ -e $stage/$rel ]] || rm -f "$path"
done < <(find "$CLONE" -type f -print0)

echo "derek.dock rebased onto the stock dock of Omarchy $(cat "$CLONE/mac/base-version" 2>/dev/null)"
# The shell keeps a plugin's old code after its files change, so restart it
# when there is one running.
if pgrep -f "quickshell.*omarchy/shell" >/dev/null; then
  omarchy-restart-shell >/dev/null 2>&1 || omarchy restart shell >/dev/null 2>&1 || true
fi
