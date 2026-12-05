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

local function find_macism()
    local search_path = PATH or os.getenv("PATH") or ""
    for dir in search_path:gmatch("[^:]+") do
        local candidate = dir .. "/macism"
        if hs.fs.attributes(candidate, "mode") == "file" then
            return candidate
        end
    end
    return nil
end

local function trim(text)
    return (text or ""):gsub("^%s+", ""):gsub("%s+$", "")
end

-- macism v4.0.0 auto-starts `macism --serve` on first invocation (no launchd
-- agent needed); run `pkill -f 'macism --serve'` after a Nix upgrade of
-- macism so callers don't keep talking to the old Nix store binary.
local macism_bin = find_macism()
if not macism_bin then
    hs.printf("Caps Lock: macism executable not found on PATH")
end

local active_task = nil
local in_flight_target = nil
local pending_target = nil

local function select_input_source(target)
    if not macism_bin then
        hs.printf(
            "Caps Lock: macism not found on PATH; cannot select %s",
            target
        )
        return
    end

    in_flight_target = target
    local task = hs.task.new(macism_bin, function(exit_code, std_out, std_err)
        local out = trim(std_out)
        local err = trim(std_err)
        if exit_code ~= 0 or out ~= "" or err ~= "" then
            hs.printf(
                "Caps Lock: macism %s exited %d (stdout=%q stderr=%q)",
                target,
                exit_code,
                out,
                err
            )
        end

        local next_target = pending_target
        pending_target = nil
        active_task = nil
        in_flight_target = nil
        if next_target then
            select_input_source(next_target)
        end
    end, { target })

    if not task then
        hs.printf("Caps Lock: could not create macism task for %s", target)
        active_task = nil
        in_flight_target = nil
        pending_target = nil
        return
    end

    active_task = task
    if not task:start() then
        hs.printf("Caps Lock: could not start macism task for %s", target)
        active_task = nil
        in_flight_target = nil
        pending_target = nil
    end
end

-- Kanata sends F20 from the built-in Caps Lock key.
hs.hotkey.bind({}, "f20", function()
    if active_task then
        local base = pending_target or in_flight_target
        pending_target = base == abc and last_cjk or abc
        return
    end
    local current = remember_input_source()
    local target = current == abc and last_cjk or abc
    select_input_source(target)
end)
