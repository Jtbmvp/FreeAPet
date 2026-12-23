--!nonstrict
-- The adapter CombatBridge asks for: quest fights in the REAL battle system, through the game's own Combat.QuestBattle.
-- It also stands the creature at its place for the player who needs it. No battle rule lives here.
-- While the creature waits its state is "Quest": the wild pet systems leave it alone, so nobody can start an
-- ordinary (capturable) battle with it and it does not walk around.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
local Placements = require(script.Parent.QuestPlacements)

local Combat = game:GetService("ServerScriptService").Server:WaitForChild("Combat")
local Adapter = {}

function Adapter.new(): any
	local Animals, Battle = require(Services.AnimalService), require(Services.BattleService)
	local BattleMath = require(game:GetService("ReplicatedStorage").Shared.BattleMath)
	local waiting: { [Player]: { [string]: any } } = {} -- key -> creature record

	-- The ground under the quest point; the part in the world wins over the table, as everywhere else.
	local function place(key: string): Vector3?
		for _, part in CollectionService:GetTagged("Phase18QuestPoint") do
			if part:IsDescendantOf(Workspace) and `{part:GetAttribute("QuestId")}.{part:GetAttribute("PointId")}` == key then
				local spot = Placements.at[key]
				return if spot and (spot.position - part.Position).Magnitude < 6 then spot.position else part.Position - Vector3.new(0, 1.5, 0)
			end
		end
		return nil
	end
	local function alive(record): boolean
		return record ~= nil and Animals.Get(record.id) == record and record.model ~= nil and record.model.PrimaryPart ~= nil
	end
	local function remove(player: Player, key: string)
		local mine = waiting[player]
		local record = mine and mine[key]
		if not record then return end
		mine[key] = nil
		if Animals.Get(record.id) == record and record.state == "Quest" then Animals.Remove(record) end
	end
	local function stand(player: Player, key: string, speciesId: string, level: number)
		local mine = waiting[player] or {}
		waiting[player] = mine
		if alive(mine[key]) then return mine[key] end
		local ground = place(key)
		local record = ground and Animals.SpawnQuestTarget(speciesId, ground, player.UserId, 1)
		if not record then return nil end
		record.level, record.hp, record.state = level, nil, "Quest"
		record.model:SetAttribute("State", "Quest")
		record.model:SetAttribute("SpawnedAt", nil)
		Animals.Rescale(record) -- shows the quest level
		local look = Placements.at[key] and Placements.at[key].look
		if look then record.model:PivotTo(CFrame.lookAlong(record.model:GetPivot().Position, look)) end
		record.model.PrimaryPart.Anchored = true
		mine[key] = record
		return record
	end
	local wanted: { [Player]: { [string]: any } } = {}
	local function arrange(player: Player)
		local want = wanted[player] or {}
		for key in waiting[player] or {} do if not want[key] then remove(player, key) end end
		for key, def in want do stand(player, key, def.speciesId, def.level) end
	end
	local leaving = Players.PlayerRemoving:Connect(function(player)
		wanted[player] = nil
		for key in waiting[player] or {} do remove(player, key) end
		waiting[player] = nil
	end)

	-- When a fight is over BattleService makes a creature that was not beaten an ordinary wild pet again. In that same
	-- frame it is taken away here, so nobody can catch it or fight it outside the quest, and a fresh one stands ready.
	local function watch(player: Player, key: string, record: any)
		while Animals.Get(record.id) == record and record.state ~= "Wild" do task.wait() end
		if waiting[player] and waiting[player][key] == record then waiting[player][key] = nil end
		if Animals.Get(record.id) == record and not record.ownerUserId then Animals.Remove(record) end
		if player.Parent then arrange(player) end
	end

	local function ready(): boolean return type(Battle.BindQuestTarget) == "function" and BattleMath.Enabled() end
	-- A frozen, weak team can lose inside Begin itself. Then nobody "is battling" any more although the fight happened, and
	-- its result arrives a moment later (deferred event). IsBusy also covers that ending, so it is not taken for a refusal.
	local battle = setmetatable({ IsBattling = Battle.IsBusy }, { __index = Battle })
	local module = Combat:FindFirstChild("QuestBattle")
	local fights = if module then require(module).new({ battle = battle, ready = ready, target = function(player: Player, spec: any)
		local record = stand(player, `{spec.questId}.{spec.definitionId}`, spec.speciesId, spec.level)
		if not record or record.state ~= "Quest" then return nil end
		record.state = "Wild" -- only until the battle takes it, in this same frame
		return record
	end }) else nil

	return {
		available = function(): boolean return fights ~= nil and fights.available() end,
		-- creatures = { ["QuestId.EncounterId"] = { speciesId, level } }: exactly these stand there for this player
		show = function(player: Player, creatures: { [string]: any })
			wanted[player] = creatures
			arrange(player)
		end,
		start = function(player: Player, spec: any, done: (any) -> ()): boolean
			local key = `{spec.questId}.{spec.definitionId}`
			local began = fights ~= nil and fights.start(player, spec, done)
			local record = waiting[player] and waiting[player][key]
			if not record then return began end
			if began then
				task.spawn(watch, player, key, record)
			elseif Animals.Get(record.id) == record and record.state == "Wild" then
				record.state = "Quest"
			end
			return began
		end,
		stop = function()
			leaving:Disconnect()
			for player in waiting do for key in waiting[player] do remove(player, key) end end
			table.clear(wanted)
		end,
	}
end

return Adapter
