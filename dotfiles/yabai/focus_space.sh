#!/usr/bin/env bash

PATH="/run/current-system/sw/bin:$PATH"

SPACE_SEL="$1"

yabai -m space --focus "$SPACE_SEL" >/dev/null 2>&1 && exit
yabai -m query --spaces has-focus --space "$SPACE_SEL" | jq -e '."has-focus"' && exit
~/.config/yabai/focus_window_in_space.sh "$SPACE_SEL" && exit

# the previous command would fail with sip enabled
# if that's the case use hammerspoon 2 to focus space instead
if [ -x /opt/homebrew/bin/hs2 ]; then
    SPACE_ID=$(yabai -m query --spaces --space "$SPACE_SEL" | jq '.id')
    echo "hs.screen.spaceForID($SPACE_ID)?.goto()" | /opt/homebrew/bin/hs2 --no-prompt >/dev/null 2>&1
fi
