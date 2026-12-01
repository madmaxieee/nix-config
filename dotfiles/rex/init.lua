-- Sidebar: cmd+s toggles it, cmd+/ toggles its activity list. Binding cmd+/
-- replaces its default (sidebar toggle); cmd+. loses its default activity toggle.
rex.unbind("cmd+/", "client.sidebar.toggle")
rex.unbind("cmd+.", "client.sidebar.activity.toggle")
rex.bind("cmd+s", "client.sidebar.toggle")
rex.bind("cmd+/", "client.sidebar.activity.toggle")

-- Go to Anything (default cmd+p) also on cmd+j.
rex.bind("cmd+j", "pane.go_to")

-- Quick navigation: cycle tabs, focus adjacent panes, jump to tabs 1-9, or
-- zoom the focused pane.
rex.bind("ctrl+space>n", "client.tab.next")
rex.bind("ctrl+space>p", "client.tab.previous")
rex.bind("ctrl+space>,", "client.tab.rename")
rex.bind("ctrl+space>z", "pane.zoom")

-- Splits: v puts the new pane on the right, - puts it below.
rex.bind("ctrl+space>v", "pane.split.right")
rex.bind("ctrl+space>-", "pane.split.down")

-- Vim-style pane focus with h/j/k/l.
for _, binding in ipairs({
	{ "h", "left" },
	{ "j", "down" },
	{ "k", "up" },
	{ "l", "right" },
}) do
	rex.bind("ctrl+space>" .. binding[1], "pane.focus", { direction = binding[2], wrap = false })
end

for index = 1, 9 do
	rex.bind("ctrl+space>" .. index, "client.tab.goto", { index = index })
end

-- Custom actions, each with its own bindings, live in actions/.
require("actions.agentmux")
require("actions.sessions")
require("actions.sesh_picker")
require("actions.quick_terminal")
require("actions.restart_agent")
require("actions.edit_scrollback")
