-- Test stand-in for CinematicDialogue: answers every page with its first option.
local Auto = {}
function Auto.eyes() return nil end
function Auto.open()
	local d = { closed = false }
	function d:ask() task.wait(0.3) return if self.closed then nil else 1 end
	function d:close() self.closed = true end
	function d:isOpen() return not self.closed end
	return d
end
return Auto