--!strict
-- Master switches. ALL OFF: Phase 18 is not active. Runtime ignores overrides outside Studio.
return table.freeze({
	runtime = false, -- everything below needs this
	quests = false, -- the four new quests and their dialogue (takes the old Talk prompts away)
	encounters = false, -- quest fights; also needs a combat adapter from Codex
	doors = false, -- interiors open by finishing the quest (needs quests and the door patches)
	shops = false, -- the four merchants
	presentation = false, -- merchants offer to browse (needs the client to start ClientMain with ShopScene)
	migration = false, -- policy approved 2026-12-22; turn on together with quests, shops and doors
})
