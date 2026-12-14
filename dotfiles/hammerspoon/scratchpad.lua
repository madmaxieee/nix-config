local M = {}

hs.window.animationDuration = 0

---@alias WindowFinder fun(): hs.window?
---@alias WindowLauncher fun(): nil
---@alias WindowHider fun(window: hs.window): nil

---@param opts {find_window: WindowFinder, launch: WindowLauncher, hide: WindowHider}
function M.toggle_scratchpad(opts)
    local window = opts.find_window()
    if not window then
        opts.launch()
        return
    end

    local focused_window = hs.window.focusedWindow()

    if focused_window and focused_window:id() == window:id() then
        opts.hide(window)
    else
        require("wm").move_window_to_current_space(window)
        window:focus()
        window:unminimize() -- noop if not minimize
    end
end

---@param app_name string
function M.toggle_app_scratchpad(app_name)
    local is_bundle_id = string.find(app_name, ".", 1, true) ~= nil
    M.toggle_scratchpad({
        find_window = function()
            local app
            if is_bundle_id then
                app = hs.application.get(app_name)
            else
                app = hs.application.find(app_name, true)
            end
            if not app then
                return nil
            end
            return app:mainWindow()
        end,
        launch = function()
            if is_bundle_id then
                hs.application.launchOrFocusByBundleID(app_name)
            else
                hs.application.launchOrFocus(app_name)
            end
        end,
        hide = function(window)
            require("wm").hide_window(window)
        end,
    })
end

-- hide_on_cmd_w migrated to Hammerspoon 2 (dotfiles/hammerspoon2/scratchpad.js)

return M
