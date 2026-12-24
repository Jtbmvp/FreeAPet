--!nonstrict
-- The cutover patches for five LIVE scripts, as exact text replacements. APPLIED 2026-12-22.
-- Kept as the record of the edits; nothing here runs by itself. With Phase 18 off (no Phase18QuestPanel, no InteriorAccess_ attribute)
-- every patched script behaves as it does today.
-- source(name, original) -> patched text; errors if the original is not the expected version.
local Patches = {}

Patches.path = {
	InteriorDoorsServer = "ServerScriptService", NpcQuestServer = "ServerScriptService",
	InteriorLockClient = "StarterPlayer.StarterPlayerScripts", NpcQuestClient = "StarterPlayer.StarterPlayerScripts",
	DailyRewardClient = "StarterPlayer.StarterPlayerScripts",
}

local edits = {
	InteriorDoorsServer = {
		{ [[-- InteriorLockClient shows the prompt as "Locked" for that player.
]], [[-- InteriorLockClient shows the prompt as "Locked" for that player.
-- Phase 18: while the new quests run, the server sets InteriorAccess_<key> (true/false) and that decides
-- instead: the interior opens by finishing the NPC's quest. Not set = the rule above.
]] },
		{ [[	if type(key) ~= "string" or player:GetAttribute(NpcMet.Attr(key)) == true then
		return false
	end
]], [[	if type(key) ~= "string" then
		return false
	end
	local access = player:GetAttribute("InteriorAccess_" .. key)
	if access == true or (access == nil and player:GetAttribute(NpcMet.Attr(key)) == true) then
		return false
	end
]] },
		{ [[		pcall(NotifyService.Send, player, {
			text = `Locked! Talk to the {if type(name) == "string" then name else key} first.`,
]], [[		local who = if type(name) == "string" then name else key
		pcall(NotifyService.Send, player, {
			text = if access == nil then `Locked! Talk to the {who} first.` else `Locked! Finish the {who}'s quest first.`,
]] },
	},
	InteriorLockClient = {
		{ [[-- (InteriorDoorsServer) still checks on enter and sends the "talk to ... first" toast.
]], [[-- (InteriorDoorsServer) still checks on enter and sends the "talk to ... first" toast.
-- Phase 18: InteriorAccess_<key> (true/false, server-set) decides instead when it is set.
]] },
		{ [[	if player:GetAttribute("NpcMet_" .. key) == true then
]], [[	local access = player:GetAttribute("InteriorAccess_" .. key)
	if access == true or (access == nil and player:GetAttribute("NpcMet_" .. key) == true) then
]] },
		{ [[		prompt.ObjectText = `Talk to the {if type(name) == "string" then name else key} first`
]], [[		local who = if type(name) == "string" then name else key
		prompt.ObjectText = if access == nil then `Talk to the {who} first` else `Finish the {who}'s quest first`
]] },
		{ [[			refresh(prompt)
		end)
		prompt.Destroying:Connect(function()
			conn:Disconnect()
]], [[			refresh(prompt)
		end)
		local accessConn = player:GetAttributeChangedSignal("InteriorAccess_" .. key):Connect(function()
			refresh(prompt)
		end)
		prompt.Destroying:Connect(function()
			conn:Disconnect()
			accessConn:Disconnect()
]] },
	},
	NpcQuestServer = {
		{ [[local function pushState(player: Player)
	local quests = questsOf(player)
]], [[-- Phase 18: while the new quests run, their Runtime keeps this BindableFunction here. It returns the
-- panel view (same shape), or nil while the profile loads. The old quests are then neither shown nor advanced.
local function newQuests(): BindableFunction?
	return game:GetService("ServerStorage"):FindFirstChild("Phase18QuestPanel") :: BindableFunction?
end

local function pushState(player: Player)
	local source = newQuests()
	if source then
		local view = source:Invoke(player)
		if view then
			StateRemote:FireClient(player, view)
		end
		return
	end
	local quests = questsOf(player)
]] },
		{ [[local function addProgress(player: Player, npcId: string, amount: number)
]], [[local function addProgress(player: Player, npcId: string, amount: number)
	if newQuests() then
		return
	end
]] },
	},
	NpcQuestClient = {
		{ [[			local wasStage = before and before.stage
			if view.stage == "ready" and wasStage == "active" then
				playSfx("complete", 0.55)
				showToast(id, `<font color="#6AE454">QUEST COMPLETE!</font>`, `Return to {npc.name} for your reward`, true)
			elseif]], [[			local wasStage = before and before.stage
			local quiet = view.name ~= nil -- Phase 18 quest: the server sends its own notifications; only the sounds stay
			if view.stage == "ready" and wasStage == "active" then
				playSfx("complete", 0.55)
				if not quiet then
					showToast(id, `<font color="#6AE454">QUEST COMPLETE!</font>`, `Return to {npc.name} for your reward`, true)
				end
			elseif]] },
		{ [[				showToast(id, `+1 {lookOf(id).item}`, `{npc.quest.label}  {view.progress}/{view.goal}`, false)
]], [[				if not quiet then
					showToast(id, `+1 {lookOf(id).item}`, `{npc.quest.label}  {view.progress}/{view.goal}`, false)
				end
]] },
	},
	DailyRewardClient = {
		{ "stampCheck: ImageLabel, shade: Frame }", "stampCheck: ImageLabel, shade: Frame, reward: (any) -> () }" },
		{ [[	if npc.rewardText then -- non-cash reward (Fisherman: shop access)
]], [[	local headParts = #rw:GetChildren()
	if npc.rewardText then -- non-cash reward (Fisherman: shop access)
]] },
		{ [[	-- right: Track toggle (active / ready) or a stamp (not started / completed)
]], [[	-- Phase 18 quests send their own reward: it replaces the contents of this box, once.
	local rewardShown = false
	local function reward(r: any)
		if rewardShown then
			return
		end
		rewardShown = true
		for n, child in rw:GetChildren() do
			if n > headParts then
				child:Destroy()
			end
		end
		image(rw, Icons.cash or "", { x = 6, y = 28, w = 50, h = 50, z = 5 })
		-- The box sets the size at every screen size: as tall as the line, smaller only if the text is too long.
		local function responsive(label: TextLabel)
			label.TextScaled = true
		end
		responsive(Html.label(rw, { text = money(r.cash), ts = 24, font = "Num", stroke = 5, color = C.Cash, x = 56, y = 36, w = 98, h = 34, ax = "Left", z = 5 }))
		image(rw, Icons.capsule or "", { x = 152, y = 28, w = 46, h = 46, z = 5 })
		Html.label(rw, { text = "x1", ts = 24, font = "Num", stroke = 5, x = 194, y = 30, w = 42, h = 46, ax = "Left", z = 5 })
		local capsule = string.gsub(r.capsule, "(%l)(%u)", "%1 %2")
		responsive(Html.label(rw, { text = `{capsule} Capsule + {r.playerXp} XP`, ts = 15, font = "Body", stroke = 3, color = C.Muted, x = 0, y = 76, w = 236, h = 22, z = 5 }))
	end
	-- right: Track toggle (active / ready) or a stamp (not started / completed)
]] },
		{ "stampCheck = stampCheck, shade = shade }", "stampCheck = stampCheck, shade = shade, reward = reward }" },
		{ [[		local objective = string.format(ui.goal, goal)
]], [[		local objective = string.format(ui.goal, goal)
		if view.name then -- Phase 18 quest
			objective = if stage == "active" then `<b>{view.name}</b>  ·  {view.objective}` else view.name
		end
		if view.reward then
			row.reward(view.reward)
		end
]] },
		{ [[			row.status.Text = `{objective} {ui.area}`
]], [[			row.status.Text = if view.name then objective else `{objective} {ui.area}`
]] },
	},
}

function Patches.source(name: string, original: string): string
	for _, e in edits[name] do
		local i, j = original:find(e[1], 1, true)
		assert(i and not original:find(e[1], j + 1, true), `{name}: not the expected version ({e[1]:sub(1, 50)})`)
		original = original:sub(1, i - 1) .. e[2] .. original:sub(j + 1)
	end
	return original
end

return Patches
