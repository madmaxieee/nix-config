-- Quake-style scratch terminal, one per session. Hiding detaches the block
-- (the shell keeps running); showing moves it into the current tab and floats it.
local util = require("actions.util")
local must, block_dir = util.must, util.block_dir

local QUICK_TERMINAL_LABEL = "Quick Terminal"
local QUICK_TERMINAL_BOUNDS = { 0.15, 0.15, 0.7, 0.7 }

rex.action({
	name = "quick_terminal",
	title = "Toggle Quick Terminal",
	run = function(ctx)
		local sid = ctx.session_id
		local view = must(rex.call("session.view", { session_id = sid }))

		-- Where each placed block lives, and which tab the key was pressed in.
		local located = {}
		for _, w in ipairs(view.windows or {}) do
			for _, layer in ipairs(w.layers or {}) do
				for _, block in ipairs(layer.blocks or {}) do
					located[block.block_id] = { window = w, layer = layer }
				end
			end
		end
		local here = ctx.block_id and located[ctx.block_id] and located[ctx.block_id].window
		if not here then
			for _, w in ipairs(view.windows or {}) do
				if w.window_id == view.active_window_id then
					here = w
				end
			end
		end
		if not here then
			return
		end

		-- The session's quick terminal, placed or detached.
		local quick
		for _, block in ipairs(must(rex.session.list_blocks({})).blocks or {}) do
			if block.label == QUICK_TERMINAL_LABEL then
				quick = block.block_id
				break
			end
		end

		if not quick then
			-- Start in the focused pane's directory. Later toggles leave it
			-- wherever it was.
			local dir = block_dir(sid, here.focused_block_id)
			must(rex.session.new_layer({
				window_id = here.window_id,
				bounds = QUICK_TERMINAL_BOUNDS,
				focus = true,
				layout = rex.layout.block({
					flavor = "com.superlogical.terminal.shell",
					label = QUICK_TERMINAL_LABEL,
					options = { cwd = dir },
				}),
			}))
			return
		end

		local where = located[quick]
		if where and where.window.window_id == here.window_id then
			if where.layer.kind == "floating" and here.focused_block_id == quick then
				must(rex.call("session.detach_block", { session_id = sid, block_id = quick }))
			else
				must(rex.session.focus_block({ block_id = quick }))
			end
			return
		end

		-- Detached or in another tab: bring it here. move_block can only place
		-- it beside a block, so split it into this tab's layout, then float it.
		local anchor
		for _, block in ipairs((here.layers[1] or {}).blocks or {}) do
			if block.block_id ~= quick then
				anchor = block.block_id
				break
			end
		end
		if not anchor then
			error("quick_terminal: no tiled pane in this tab to anchor to", 0)
		end
		must(rex.call("session.move_block", {
			session_id = sid,
			block_id = quick,
			anchor_block_id = anchor,
		}))
		must(rex.call("session.float_block", {
			session_id = sid,
			block_id = quick,
			bounds = QUICK_TERMINAL_BOUNDS,
		}))
		must(rex.session.focus_block({ block_id = quick }))
	end,
})

rex.bind("alt+i", "quick_terminal")
