--!strict
-- Pure restriction check for a quest encounter spec. validator(spec) has the exact
-- signature of the existing WildEncounter `hooks.validate(user, request)` extension,
-- which runs before any item or capsule is prepared, so a rejection consumes nothing.
local Policy = {}

function Policy.allows(spec: any, kind: unknown): (boolean, string?)
	if kind == "capsule" then
		if not spec.allowBag then return false, spec.bagLockedText end
		if not spec.allowCapture then return false, "This creature cannot be captured." end
	elseif kind == "item" and not spec.allowBag then
		return false, spec.bagLockedText
	end
	return true, nil
end

function Policy.validator(spec: any): (number, any) -> boolean
	return function(user, request)
		return user == spec.ownerUserId and type(request) == "table" and (Policy.allows(spec, request.kind))
	end
end

-- For the HUD: visible but greyed, padlock, tooltip text.
function Policy.bagView(spec: any): any
	return table.freeze({ visible = true, enabled = spec.allowBag, locked = not spec.allowBag, tooltip = spec.bagLockedText })
end

return table.freeze(Policy)
