-- Helpers shared by the custom actions.
local M = {}

function M.must(result, err)
	if err then
		error(err, 0)
	end
	return result
end

-- The local directory a pane is working in, or nil. Reads the foreground
-- process's real cwd rather than the OSC 7 report, which a remote shell can
-- send too. For a pane running ssh, that is where ssh was started.
function M.block_dir(sid, block_id)
	local p = block_id and rex.call("block.method", { session_id = sid, block_id = block_id, method = "process" })
	local fg = p and (p.foreground or p.child)
	return fg and fg.cwd
end

return M
