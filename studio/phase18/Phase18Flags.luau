--!strict
-- Master switches. ALL ON since 2026-12-23, approved by the owner; live from the next publish. Off again: runtime = false.
-- Runtime ignores overrides outside Studio.
return table.freeze({
	runtime = true, -- everything below needs this
	quests = true, -- the four new quests and their dialogue (takes the old Talk prompts away)
	encounters = true, -- quest fights; also needs a combat adapter from Codex
	doors = true, -- interiors open by finishing the quest (needs quests and the door patches)
	shops = true, -- the four merchants
	presentation = true, -- merchants offer to browse (needs the client to start ClientMain with ShopScene)
	migration = true, -- policy approved 2026-12-22; turn on together with quests, shops and doors
})
