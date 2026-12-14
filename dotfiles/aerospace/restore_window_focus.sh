#!/usr/bin/env bash

PATH="/run/current-system/sw/bin:$PATH"
PATH="/opt/homebrew/bin:$PATH"

# using hammerspoon 2 here because sometimes aerospace list-windows returns the wrong focused window
focused_win_id="$(echo 'hs.window.focusedWindow()?.id' | hs2 --no-prompt)"
current_space_win_ids="$(aerospace list-windows --workspace focused --format '%{window-id}')"

if ! echo "$current_space_win_ids" | grep -q "^$focused_win_id$"; then
  first_win_id="$(echo "$current_space_win_ids" | head -n 1)"
  if [ -n "$first_win_id" ]; then
    echo "hs.window.forID($first_win_id)?.focus()" | hs2 --no-prompt >/dev/null
  fi
fi
