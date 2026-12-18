--!nonstrict
-- ServerScriptService.NpcMet (2026-12-18): "has this player talked to that outdoor story NPC yet?"
-- The interior doors need it: Igloo -> Ice Fisherman, Pyramid -> Thirsty Man, Cabin -> Fisherman,
-- Castle -> Old Man (door part attributes RequiresNpc = key, RequiresNpcName = shown name).
-- Saved as data.npcMet[key] = true on the first talk (each NPC server calls Mark in its open()).
-- Older profiles count too: a quest entry (data.npcQuests[key]) or that NPC's own non-empty state table.
-- The server mirrors it into the player attribute NpcMet_<key> (server-set, so it can be trusted):
-- InteriorDoorsServer checks it on enter and InteriorLockClient shows the door as locked.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local QuestData = require(ReplicatedStorage:WaitForChild("NpcQuests"):WaitForChild("QuestData"))
local PlayerData = require(ServerScriptService:WaitForChild("Server"):WaitForChild("Services"):WaitForChild("PlayerDataService"))

local M = {}
M.SAVE_KEY = "npcMet"
-- key (= QuestData id) -> that NPC's own save table
M.STATE_KEYS = { Fisher = "fisherman", Thirsty = "thirstyMan", IceFisher = "iceFisherman", OldMan = "oldMan" }

function M.Attr(key: string): string
	return "NpcMet_" .. key
end

function M.Has(data: any, key: string): boolean
	local met = data[M.SAVE_KEY]
	if type(met) == "table" and met[key] == true then
		return true
	end
	local quests = data[QuestData.SAVE_KEY]
	if type(quests) == "table" and quests[key] ~= nil then
		return true
	end
	local state = data[M.STATE_KEYS[key] or ""]
	return type(state) == "table" and next(state) ~= nil
end

function M.Mark(player: Player, data: any, key: string)
	if type(data[M.SAVE_KEY]) ~= "table" then
		data[M.SAVE_KEY] = {}
	end
	data[M.SAVE_KEY][key] = true
	player:SetAttribute(M.Attr(key), true)
end

function M.Sync(player: Player, data: any)
	for key in M.STATE_KEYS do
		player:SetAttribute(M.Attr(key), M.Has(data, key))
	end
end

local function watch(player: Player)
	for _ = 1, 120 do
		local data = PlayerData.Get(player)
		if data and PlayerData.IsReady(player) then
			M.Sync(player, data)
			return
		end
		if not player.Parent then
			return
		end
		task.wait(0.5)
	end
end
Players.PlayerAdded:Connect(watch)
for _, p in Players:GetPlayers() do
	task.spawn(watch, p)
end

-- Studio-only QA hook: "lock" key hides one NPC as not met for this session only (no save change),
-- "sync" puts the attributes back from the profile.
if game:GetService("RunService"):IsStudio() then
	local hook = Instance.new("BindableFunction")
	hook.Name = "NpcMetStudioTest"
	hook.OnInvoke = function(player: Player, what: string, key: string?)
		local data = PlayerData.Get(player)
		if what == "lock" and type(key) == "string" then
			player:SetAttribute(M.Attr(key), false)
		elseif what == "sync" and data then
			M.Sync(player, data)
		end
		local out = {}
		for k in M.STATE_KEYS do
			out[k] = player:GetAttribute(M.Attr(k)) == true
		end
		return game:GetService("HttpService"):JSONEncode(out)
	end
	hook.Parent = game:GetService("ServerStorage")
end

return M
