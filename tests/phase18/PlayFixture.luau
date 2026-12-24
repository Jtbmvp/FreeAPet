--!nonstrict
-- STUDIO TEST ONLY. In-memory services for Runtime, so a Play test never touches a real profile or save.
-- The combat stub is not a battle: it reports whatever outcome the test sets.
assert(game:GetService("RunService"):IsStudio(), "Studio only")
local Fixture = {}

function Fixture.build(): any
	local f = { profiles = {}, saves = 0, outcome = "Victory", fights = 0, notes = {}, busy = false }
	local function get(player)
		if not f.profiles[player] then
			f.profiles[player] = { schemaVersion = 3, cash = 5000, capsules = 0, playerTotalXp = 0, npcQuests = {}, npcMet = {},
				inventory = { version = 1, items = {}, cosmetics = {} }, commerce = { revision = 0, receipts = {} } }
		end
		return f.profiles[player]
	end
	f.get = get
	f.services = {
		PlayerData = {
			Get = get, IsReady = function() return true end, SaveNow = function() f.saves += 1 end,
			SaveConfirmed = function(player, check, done) f.saves += 1 if check(get(player)) then done(get(player)) end end,
			OnLoaded = function(hook) for _, p in game:GetService("Players"):GetPlayers() do task.defer(hook, p, get(p)) end end,
		},
		PlayerState = {
			AddCash = function(player, n) get(player).cash += n end,
			TrySpend = function(player, n) local d = get(player) if d.cash < n then return false end d.cash -= n return true end,
		},
		Guard = { IsBusy = function() return f.busy end },
		Progression = { GrantPlayerXp = function(player, n) get(player).playerTotalXp += n return true end },
		Inventory = { Get = function() return { freeSlots = 10 } end },
	}
	f.combat = {
		available = function() return true end,
		start = function(_, spec, done)
			f.fights += 1
			task.delay(0.5, done, { encounterId = spec.encounterId, questId = spec.questId, ownerUserId = spec.ownerUserId, speciesId = spec.speciesId, outcome = f.outcome })
			return true
		end,
	}
	f.notify = function(_, text) table.insert(f.notes, text) end
	return f
end

-- Temporary grey blocks standing in for Claude 1's props, in a row in front of `origin`.
function Fixture.points(origin: CFrame): Folder
	local folder = Instance.new("Folder")
	folder.Name = "Phase18TestPoints"
	for i, p in require(script.Parent.QuestObjectives).allPoints() do
		local part = Instance.new("Part")
		part.Name, part.Size, part.Anchored, part.CanCollide = p.pointId, Vector3.new(1.5, 1.5, 1.5), true, false
		part.CFrame = origin * CFrame.new(i * 25, 0, 0)
		part:SetAttribute("QuestId", p.questId)
		part:SetAttribute("PointId", p.pointId)
		part.Parent = folder
		game:GetService("CollectionService"):AddTag(part, "Phase18QuestPoint")
	end
	folder.Parent = workspace
	return folder
end

return Fixture
