-- Base map comes from `pkgs.sketchybar-app-font` via SketchyBar's Lua env.
local ok, base = pcall(require, "sketchybar_app_font_icon_map")
if not ok then
    io.stderr:write(
        "icon_map: failed to load sketchybar_app_font_icon_map: "
            .. tostring(base)
            .. "\n"
    )
    base = { Default = ":default:" }
end

local overrides = {
    -- keep-sorted start
    ["Cider V"] = ":code:",
    ["Gemini (Dogfood)"] = ":gemini:",
    ["Google Calendar"] = ":calendar:",
    ["Google Tasks"] = ":things:",
    ["Jetski Web"] = ":antigravity:",
    ["KiteTasks"] = ":things:",
    ["Modrinth App"] = ":minecraft:",
    ["Pocket Casts"] = ":broadcasts:",
    ["stremio"] = ":youtube:",
    -- keep-sorted end
}

local icon_map = {}
for app, icon in pairs(base) do
    icon_map[app] = icon
end
for app, icon in pairs(overrides) do
    icon_map[app] = icon
end

return icon_map
