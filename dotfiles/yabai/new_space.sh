#!/usr/bin/env bash

PATH="/run/current-system/sw/bin:/opt/homebrew/bin:$PATH"

if yabai -m space --create mouse; then
    last_space=$(yabai -m query --spaces --display | jq 'map(select(."is-native-fullscreen" == false))[-1].index')
    ~/.config/yabai/focus_space.sh "$last_space"
else
    # space creation fails with SIP enabled; let hammerspoon 2 add and focus it
    echo 'hs.screen.main()?.addSpace().then((space) => space.goto())' | hs2 --no-prompt >/dev/null 2>&1
fi
