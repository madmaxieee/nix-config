hs.loadSpoon("EmmyLua")

require("hs.ipc")
require("reload")

pcall(require, "nix_path")

NIX_PATH = NIX_PATH or nil
if NIX_PATH then
	PATH = table.concat({ NIX_PATH, "/opt/homebrew/bin", os.getenv("PATH") }, ":")
else
	PATH = table.concat({ "/opt/homebrew/bin", os.getenv("PATH") }, ":")
end

hs.application.enableSpotlightForNameSearches(true)

hs.window.animationDuration = 0

-- Leader mode, lock mode, WM bindings and globals migrated to Hammerspoon 2
-- (dotfiles/hammerspoon2/{leader-mode,aerospace,bindings,focus,init}.js)
-- require("wm")
-- require("bindings")
-- require("globals")

-- Migrated to Hammerspoon 2 (dotfiles/hammerspoon2/input-source.js)
-- if require("my_config").caps_lock_switches_input_source then
--     require("input-source")
-- end
