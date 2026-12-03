local abc = "com.apple.keylayout.ABC"
local shuangpin = "com.apple.inputmethod.TCIM.Shuangpin"
local cjk_sources = {
    [shuangpin] = true,
    ["com.siansiansu.inputmethod.TaigiKeyboard"] = true,
}

local settings_key = "lastCJKInputSource"
local last_cjk = hs.settings.get(settings_key)
if not cjk_sources[last_cjk] then
    last_cjk = shuangpin
end

local function remember_input_source()
    local current = hs.keycodes.currentSourceID()
    if cjk_sources[current] and current ~= last_cjk then
        last_cjk = current
        hs.settings.set(settings_key, current)
    end
    return current
end

-- Remember the last CJK input source even when it was selected from the input menu.
hs.keycodes.inputSourceChanged(remember_input_source)
remember_input_source()

-- Kanata sends F20 from the built-in Caps Lock key.
hs.hotkey.bind({}, "f20", function()
    local current = remember_input_source()
    local target = current == abc and last_cjk or abc
    if not hs.keycodes.currentSourceID(target) then
        hs.printf("Caps Lock: could not select input source %s", target)
    end
end)
