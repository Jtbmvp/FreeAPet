--!strict
-- One conversation for all four quest NPCs; replaces the four near-identical dialogue servers at cutover.
-- Pure: returns what to show. The client can only pick an option this session was offered.
-- deps: everything QuestRewards needs, plus event(player, name, questId, result?) for toasts and tracker.
--       name = "Met" | "Accepted" | "Claimed" | "CapsuleGranted"
-- lines[questId] = QuestConversation.merge(the NPC's live LINES, QuestDialogue[questId])
local Registry = require(script.Parent.QuestRegistry)
local State = require(script.Parent.QuestState)
local Rewards = require(script.Parent.QuestRewards)

local Talk = {}
Talk.__index = Talk
Talk.DISTANCE = 16
local FULL = "You can't carry another of these capsules. Use one, then come back. I'll keep it for you."

-- Option labels: the live wording. Only the Fisherman's accept line changed (it said "capture").
local LABELS: any = {
	MissingCatch = { accept = "I'll take care of it.", later = "Not now.", accepted = "Leave it to me.", claim = "You're welcome!", story = "Tell me about Bram." },
	LastDrop = { what = "What happened to you?", accept = "I'll help you.", later = "Sorry, I have to go.", accepted = "Hang in there.", claim = "You're welcome!", story = "Tell me about the Old Mummy." },
	FrozenTrial = { what = "What happened to your fish?", accept = "I'll help you.", later = "Sorry, I have to go.", accepted = "Leave it to me.", claim = "You're welcome!", story = "Tell me about Mr. Frost." },
	RoyalRelic = { what = "Why do you look so tired?", accept = "Can I help you?", later = "Sorry, I have to go.", accepted = "Leave it to me.", claim = "Sleep well!", story = "Tell me about Sir Gareth." },
}

function Talk.merge(base: any, changes: any): any
	local out = table.clone(base)
	out.story = table.clone(base.story)
	for key, value in changes do
		if key == "story" then
			for page, text in value do
				assert(out.story[page], "no story page " .. page)
				out.story[page] = text
			end
		else
			out[key] = value
		end
	end
	out.gift, out.again = nil, nil -- the capsule is now the quest reward
	return out
end

function Talk.new(deps: any, sessions: any, lines: any): any
	for _, id in Registry.order do
		local text = assert(lines[id], "no lines for " .. id)
		for _, key in { "offer", "accepted", "active", "ready", "thanks", "menu", "storyEnd", "busy" } do
			assert(type(text[key]) == "string", `{id} has no line "{key}"`)
		end
		assert(#text.story > 0 and (LABELS[id].what == nil or type(text.what) == "string"), id .. " is incomplete")
	end
	return setmetatable({ deps = deps, sessions = sessions, lines = lines }, Talk) :: any
end

local function show(s: any, node: string, text: string, options: { { string } }, step: number?): any
	local offered, list = {}, {}
	for _, o in options do
		offered[o[1]] = true
		table.insert(list, { id = o[1], label = o[2] })
	end
	s.node, s.offered, s.step = node, offered, step or 0
	return { ok = true, sessionId = s.id, npc = s.npcId, node = node, text = text, options = list }
end

local function menu(s: any, text: string): any
	return show(s, "menu", text, { { "story", LABELS[s.questId].story }, { "bye", "Goodbye." } })
end

-- Called by the server when the NPC's prompt fires, never by a client request.
function Talk.open(self: any, player: any, questId: string): any
	local def = Registry.byId[questId]
	if not def or not self.deps.isReady(player) then return nil end
	local s = self.sessions:open(player, "Dialogue", def.npc, Talk.DISTANCE)
	if not s then return nil end
	s.questId = questId
	self.deps.event(player, "Met", questId)
	local text, label = self.lines[questId], LABELS[questId]
	local status = State.status(self.deps.get(player), questId)
	if status == "NotAccepted" then
		local options = { { "accept", label.accept }, { "later", label.later } }
		if label.what then table.insert(options, 1, { "what", label.what }) end
		return show(s, "offer", text.offer, options)
	elseif status == "Active" then
		return show(s, "active", text.active, { { "bye", "I'm on it." } })
	elseif status == "Claimed" then
		return menu(s, text.menu)
	end
	return show(s, "ready", text.ready, { { "claim", label.claim } })
end

function Talk.choose(self: any, player: any, sessionId: unknown, option: unknown): any
	local s, problem = self.sessions:check(player, sessionId, "Dialogue")
	if not s then return { ok = false, code = problem } end
	if type(option) ~= "string" or not s.offered[option] then return { ok = false, code = "InvalidOption" } end
	if not self.deps.isReady(player) then return { ok = false, code = "ProfileNotReady" } end
	local id = s.questId
	local text, label = self.lines[id], LABELS[id]
	if option == "what" then
		return show(s, "what", text.what, { { "accept", label.accept }, { "later", label.later } })
	elseif option == "accept" then
		if State.accept(self.deps.get(player), id, self.deps.now()) then
			self.deps.event(player, "Accepted", id)
			return show(s, "accepted", text.accepted, { { "bye", label.accepted } })
		end
	elseif option == "claim" then
		local result = Rewards.claim(self.deps, player, id)
		if result.ok then
			self.deps.event(player, "Claimed", id, result)
			return menu(s, text.thanks)
		elseif result.code == "Busy" or result.code == "Failed" then
			return show(s, "ready", text.busy, { { "claim", "Try again." }, { "bye", "Goodbye." } })
		elseif result.code == "CapsuleStackFull" then
			return show(s, "ready", FULL, { { "bye", "Goodbye." } })
		end
	elseif option == "story" or option == "next" then
		local page = if option == "story" then 1 else s.step + 1
		if text.story[page] then
			return show(s, "story", text.story[page], { { "next", "Continue." } }, page)
		end
		local owed = Rewards.collectOwed(self.deps, player, id)
		if owed == "Busy" then
			return show(s, "story", text.busy, { { "next", "Try again." } }, #text.story)
		elseif owed == "CapsuleStackFull" then
			return show(s, "storyEnd", FULL, { { "menu", "Got it." } })
		elseif owed == "Granted" then
			self.deps.event(player, "CapsuleGranted", id)
		end
		return show(s, "storyEnd", text.storyEnd, { { "menu", "Got it." } })
	elseif option == "menu" then
		return menu(s, text.menu)
	end
	self.sessions:close(player, "Finished") -- bye, later, or the quest changed meanwhile
	return { ok = true, closed = true }
end

return Talk
