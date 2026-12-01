-- Show the sesh picker in a floating terminal so fzf does not cover the tab.
rex.action({
	name = "sesh_picker",
	title = "Toggle Sesh Picker",
	run = function(ctx)
		local listed, list_err = rex.session.list_blocks({})
		if list_err then
			error(list_err, 0)
		end
		local window_id
		for _, block in ipairs(listed.blocks or {}) do
			if block.block_id == ctx.block_id then
				window_id = block.window_id
				break
			end
		end
		local closed = false
		for _, block in ipairs(listed.blocks or {}) do
			if
				block.label == "Sesh Picker"
				and block.placement == "placed"
				and (not window_id or block.window_id == window_id)
			then
				local _, close_err = rex.call("block.close", {
					session_id = ctx.session_id,
					block_id = block.block_id,
				})
				if close_err then
					error(close_err, 0)
				end
				closed = true
			end
		end
		if closed then
			return
		end
		-- This Lua runs on the server that owns the keymap (the Mac's, when
		-- the Mac app is attached to a remote host), but the layer's command
		-- runs on the session's host. Resolve the path there, not here.
		local command = {
			"sh",
			"-c",
			'exec python3 "${XDG_CONFIG_HOME:-$HOME/.config}/rex/sesh-picker.py" "$@"',
			"sesh-picker",
		}
		if ctx.client_id then
			table.insert(command, ctx.client_id)
		end
		local _, err = rex.session.new_layer({
			bounds = { 0.225, 0.12, 0.55, 0.76 },
			focus = true,
			layout = rex.layout.block({
				flavor = "com.superlogical.terminal.shell",
				label = "Sesh Picker",
				options = { command = command },
			}),
		})
		if err then
			error(err, 0)
		end
	end,
})

rex.bind("cmd+k", "sesh_picker")
rex.bind("ctrl+alt+k", "sesh_picker")
rex.bind("ctrl+space>t", "sesh_picker")
rex.bind("ctrl+space>s", "sesh_picker")
