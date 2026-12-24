--!strict
-- Owns every animal that exists in the world: spawning wild animals in
-- their biome and wandering. GUI intents go through WorldInteractionService; other services
-- change an animal's state through this module.

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimalMath = require(ReplicatedStorage.Shared.AnimalMath)
local Config = require(ReplicatedStorage.Shared.Config)
local Types = require(ReplicatedStorage.Shared.Types)
local BattleMath = require(ReplicatedStorage.Shared.BattleMath)
local AnimalFactory = require(script.Parent.Parent.Animals.AnimalFactory)

-- Following = equipped in its owner's battle team (one cosmetic leader).
export type AnimalState = "Wild" | "Carried" | "Inventory" | "InBase" | "Following" | "Battling"

export type AnimalRecord = {
	id: string,
	speciesId: string,
	size: number,
	legacyScaleFloor: number?,
	legacyIncomeFloor: number?,
	state: AnimalState,
	ownerUserId: number?,
	carrier: Player?,
	slot: number?, -- base slot index while InBase
	homeArea: BasePart?,
	homePosition: Vector3,
	roamFree: boolean, -- dropped outside its spawn area: wanders near where it fell
	model: Model?,
	nextMoveAt: number,
	origin: Types.PetOrigin?, -- set when first caught from the wild
	level: number, -- battle level
	xp: number,
	hp: number?, -- battle health; nil = full
}

local AnimalService = {}

local records: { [string]: AnimalRecord } = {}
-- Spawn areas come from Workspace.Map.SpawnAreas. An area with a SpeciesId
-- attribute only spawns that species (Rare = true marks the hidden spot used
-- by the daily rare); areas without one take any species of their BiomeId.
local spawnAreasByBiome: { [string]: { BasePart } } = {}
local spawnAreasBySpecies: { [string]: { BasePart } } = {}
local rareAreasBySpecies: { [string]: { BasePart } } = {}
local animalsFolder: Folder
local rng = Random.new()

local function rollSize(): number
	local economy = Config.Economy
	return economy.sizeMin + (economy.sizeMax - economy.sizeMin) * rng:NextNumber() ^ economy.sizeSkew
end

local function rollSpecies(biomeId: string): string?
	local total = 0
	local options = {}
	for id, species in Config.Species do
		if species.biome == biomeId then
			total += species.spawnWeight
			table.insert(options, { id = id, weight = species.spawnWeight })
		end
	end
	local pick = rng:NextNumber() * total
	for _, option in options do
		pick -= option.weight
		if pick <= 0 then
			return option.id
		end
	end
	return nil
end

local function randomPointIn(area: BasePart): Vector3
	local half = area.Size / 2
	local localPoint = Vector3.new(rng:NextNumber(-half.X, half.X), 0, rng:NextNumber(-half.Z, half.Z))
	return (area.CFrame * CFrame.new(localPoint)).Position
end

local function clampToArea(area: BasePart, point: Vector3): Vector3
	local localPoint = area.CFrame:PointToObjectSpace(point)
	local half = area.Size / 2
	local clamped =
		Vector3.new(math.clamp(localPoint.X, -half.X, half.X), 0, math.clamp(localPoint.Z, -half.Z, half.Z))
	return area.CFrame:PointToWorldSpace(clamped)
end

-- Horizontal half-size of an animal: prompts and range checks start at its
-- edge, so big animals are as easy to reach as small ones.
function AnimalService.Radius(model: Model): number
	local size = model:GetExtentsSize()
	return math.max(size.X, size.Z) / 2
end

-- Model scale for the record: species height (set by the factory) x individual size x level scale.
local function targetScale(record: AnimalRecord, model: Model): number
	local base = model:GetAttribute("BaseScale")
	return (if typeof(base) == "number" then base else 1)
		* record.size
		* AnimalMath.ScaleFor(record.level, record.legacyScaleFloor)
end

-- Builds the model at the record's size and level and puts it in the world.
local function createModel(record: AnimalRecord, cframe: CFrame): Model
	local model = AnimalFactory.Build(record.speciesId)
	model:ScaleTo(targetScale(record, model))
	model:SetAttribute("AnimalId", record.id)
	model:SetAttribute("SpeciesId", record.speciesId)
	-- Display-only value for the client nametag ("$7/s").
	model:SetAttribute(
		"PetIncome",
		AnimalMath.ValuePerSecond(record.speciesId, record.size, record.level, record.legacyIncomeFloor)
	)
	model:SetAttribute("OwnerUserId", record.ownerUserId)
	model:PivotTo(cframe)
	model:SetAttribute("State", record.state)
	model.Parent = animalsFolder
	local root = model.PrimaryPart :: BasePart
	root:SetNetworkOwner(nil)
	record.model = model
	return model
end

local function placeOnGround(position: Vector3, model: Model?): CFrame
	local height = if model then model:GetExtentsSize().Y / 2 else 2
	local yaw = rng:NextNumber(0, math.pi * 2)
	return CFrame.new(position.X, position.Y + height + 0.5, position.Z) * CFrame.Angles(0, yaw, 0)
end

local function pickArea(speciesId: string, rare: boolean?): BasePart?
	local areas = rare and rareAreasBySpecies[speciesId]
		or spawnAreasBySpecies[speciesId]
		or (Config.Species[speciesId].biome and spawnAreasByBiome[Config.Species[speciesId].biome :: string])
	if not areas or #areas == 0 then
		return nil
	end
	return areas[rng:NextInteger(1, #areas)]
end

local function addArea(byKey: { [string]: { BasePart } }, key: string, area: BasePart)
	byKey[key] = byKey[key] or {}
	table.insert(byKey[key], area)
end

-- Reads spawn areas from the map. Primary source: BaseParts anywhere under
-- Map.SpawnAreas (nested folders allowed) with SpeciesId / BiomeId / Rare
-- attributes. Fallback for maps that only carry the design markers
-- (PetSpawn_<SpeciesId> / RarePetSpawn_<SpeciesId> parts anywhere under Map):
-- used only for species with no attributed area of that kind.
local function collectSpawnAreas(map: Instance)
	local folder = map:WaitForChild("SpawnAreas", 5)
	if folder then
		for _, area in folder:GetDescendants() do
			if area:IsA("BasePart") then
				local speciesId = area:GetAttribute("SpeciesId")
				local biomeId = area:GetAttribute("BiomeId")
				if typeof(speciesId) == "string" and speciesId ~= "" then
					local byKind = if area:GetAttribute("Rare")
						then rareAreasBySpecies
						else spawnAreasBySpecies
					addArea(byKind, speciesId, area)
				elseif typeof(biomeId) == "string" then
					addArea(spawnAreasByBiome, biomeId, area)
				end
			end
		end
	else
		warn("[AnimalService] Workspace.Map.SpawnAreas not found; looking for PetSpawn_* markers")
	end

	local attributedNormal = table.clone(spawnAreasBySpecies)
	local attributedRare = table.clone(rareAreasBySpecies)
	local fromMarkers = 0
	for _, part in map:GetDescendants() do
		if part:IsA("BasePart") and not (folder and part:IsDescendantOf(folder)) then
			local rareId = string.match(part.Name, "^RarePetSpawn_(%w+)$")
			local speciesId = rareId or string.match(part.Name, "^PetSpawn_(%w+)$")
			local species = if speciesId then Config.Species[speciesId] else nil
			if speciesId and species and species.biome and not species.starter then
				local attributed = if rareId then attributedRare else attributedNormal
				if not attributed[speciesId] then
					addArea(if rareId then rareAreasBySpecies else spawnAreasBySpecies, speciesId, part)
					fromMarkers += 1
				end
			end
		end
	end
	if fromMarkers > 0 then
		warn(`[AnimalService] {fromMarkers} spawn area(s) taken from PetSpawn_* markers`)
	end

	local missing = {}
	for id, species in Config.Species do
		local biome = species.biome
		if biome and not species.starter and not (spawnAreasBySpecies[id] or spawnAreasByBiome[biome]) then
			table.insert(missing, id)
		end
	end
	if #missing > 0 then
		table.sort(missing)
		warn(`[AnimalService] No spawn area for: {table.concat(missing, ", ")}`)
	end
end

function AnimalService.SpawnWild(biomeId: string, forcedSpeciesId: string?, rare: boolean?): AnimalRecord?
	local speciesId = forcedSpeciesId or rollSpecies(biomeId)
	if speciesId and Config.Species[speciesId] and Config.Species[speciesId].starter then
		return nil -- starters can never enter the wild
	end
	local area = speciesId and pickArea(speciesId, rare)
	if not speciesId or not area then
		return nil
	end
	local position = randomPointIn(area)
	local record: AnimalRecord = {
		id = HttpService:GenerateGUID(false),
		speciesId = speciesId,
		size = rollSize(),
		state = "Wild",
		ownerUserId = nil,
		carrier = nil,
		slot = nil,
		homeArea = area,
		homePosition = position,
		roamFree = false,
		model = nil,
		nextMoveAt = 0,
		level = rng:NextInteger(BattleMath.WildLevelRange(speciesId)),
		xp = 0,
	}
	records[record.id] = record
	createModel(record, placeOnGround(position, nil))
	return record
end

-- Restores an owned record without a world model. A live record takes
-- precedence so a stale save cannot duplicate a transferred pet.
function AnimalService.Restore(id: string, saved: Types.SavedAnimal, ownerUserId: number): AnimalRecord?
	local speciesId = saved.speciesId
	local existing = records[id]
	if existing then
		return existing
	end
	local area = Config.Species[speciesId] and pickArea(speciesId)
	if not Config.Species[speciesId] then
		return nil
	end
	local record: AnimalRecord = {
		id = id,
		speciesId = speciesId,
		size = saved.size,
		legacyScaleFloor = saved.legacyScaleFloor,
		legacyIncomeFloor = saved.legacyIncomeFloor,
		state = "Inventory",
		ownerUserId = ownerUserId,
		carrier = nil,
		slot = nil,
		homeArea = area,
		homePosition = if area then randomPointIn(area) else Vector3.new(0, 0, 0),
		roamFree = false,
		model = nil,
		nextMoveAt = 0,
		origin = saved.origin,
		level = saved.level or 1,
		xp = saved.xp or 0,
		hp = saved.hp,
	}
	records[id] = record
	return record -- reserve records have no world model
end

-- Inventory has no world representation. Owned pets never become wild/loose
-- when a carrier dies, a base fills up, or the player teleports.
function AnimalService.Store(record: AnimalRecord)
	if record.model then
		record.model:Destroy()
	end
	record.model, record.carrier = nil, nil
	record.state = "Inventory"
end

function AnimalService.EnsureModel(record: AnimalRecord): Model
	return record.model or createModel(record, placeOnGround(record.homePosition, nil))
end

function AnimalService.ReturnHome(record: AnimalRecord)
	if record.ownerUserId then
		AnimalService.Store(record)
		return
	end
	if record.model then
		record.model:Destroy()
	end
	record.model, record.carrier = nil, nil
	record.state = "Wild"
	record.homeArea = pickArea(record.speciesId) or record.homeArea
	record.homePosition = randomPointIn(assert(record.homeArea, "Wild pet has no spawn area"))
	record.roamFree = false
	createModel(record, placeOnGround(record.homePosition, nil))
end

-- Gives an animal a new area to live in (its owner's base): it appears at
-- a random spot there and wanders inside it. Catching is switched off; the
-- caller sets the state.
function AnimalService.SetHomeArea(record: AnimalRecord, area: BasePart)
	local model = AnimalService.EnsureModel(record)
	if not model or not model.PrimaryPart then
		return
	end
	record.homeArea = area
	record.homePosition = randomPointIn(area)
	record.roamFree = false
	record.nextMoveAt = os.clock() + rng:NextNumber(0.5, 2)
	local root = model.PrimaryPart
	root.Anchored = false
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.EvaluateStateMachine = true
	end
	model:PivotTo(placeOnGround(record.homePosition, model))
end

-- Parks an animal at a fixed spot: no walking, no catching.
function AnimalService.ParkAt(record: AnimalRecord, standOn: CFrame)
	local model = AnimalService.EnsureModel(record)
	if not model or not model.PrimaryPart then
		return
	end
	local root = model.PrimaryPart
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.EvaluateStateMachine = false
	end
	root.Anchored = true
	model:PivotTo(standOn * CFrame.new(0, model:GetExtentsSize().Y / 2, 0))
end

-- Refresh appearance after a level change, outside battle playback.
function AnimalService.Rescale(record: AnimalRecord)
	local model = record.model
	if model then
		local goal = targetScale(record, model)
		if math.abs(model:GetScale() - goal) > 0.005 then
			model:ScaleTo(goal)
		end
		model:SetAttribute(
			"PetIncome",
			AnimalMath.ValuePerSecond(record.speciesId, record.size, record.level, record.legacyIncomeFloor)
		)
	end
end

function AnimalService.Remove(record: AnimalRecord)
	if record.model then
		record.model:Destroy()
	end
	records[record.id] = nil
end

function AnimalService.Get(id: string): AnimalRecord?
	return records[id]
end

function AnimalService.All(): { [string]: AnimalRecord }
	return records
end

local function countWild(biomeId: string): number
	local count = 0
	for _, record in records do
		if record.state == "Wild" and Config.Species[record.speciesId].biome == biomeId then
			count += 1
		end
	end
	return count
end

local function wanderStep(now: number)
	local radius = Config.Gameplay.spawning.wanderRadius
	for _, record in records do
		local model = record.model
		local wanders = record.state == "Wild" or record.state == "InBase"
		if model and wanders and now >= record.nextMoveAt then
			local humanoid = model:FindFirstChildOfClass("Humanoid")
			if humanoid then
				local offset =
					Vector3.new(rng:NextNumber(-radius, radius), 0, rng:NextNumber(-radius, radius))
				local goal = if record.roamFree
					then record.homePosition + offset * 0.25
					else clampToArea(
						assert(record.homeArea, "Wandering pet has no home area"),
						record.homePosition + offset
					)
				humanoid:MoveTo(goal)
			end
			record.nextMoveAt = now + rng:NextNumber(3, 7)
		end
	end
end

function AnimalService.Start()
	-- Each model shows its record's state ("State" attribute) so clients can
	-- tell base and team pets from wild ones (Show pets toggle).
	task.spawn(function()
		while true do
			task.wait(0.5)
			for _, record in records do
				local model = record.model
				if model and model:GetAttribute("State") ~= record.state then
					model:SetAttribute("State", record.state)
				end
			end
		end
	end)
	-- Timeouts so a missing map piece warns instead of stalling every later service.
	local map = workspace:WaitForChild("Map", 10)
	if map then
		collectSpawnAreas(map)
	else
		warn("[AnimalService] Workspace.Map not found: no wild spawns")
	end

	local folder = Instance.new("Folder")
	folder.Name = "Animals"
	folder.Parent = workspace
	animalsFolder = folder

	-- Fill every biome up to its target, then keep it topped up.
	task.spawn(function()
		local target = Config.Gameplay.spawning.animalsPerBiome
		while true do
			for biomeId in Config.Biomes do
				for _ = countWild(biomeId) + 1, target do
					AnimalService.SpawnWild(biomeId)
				end
			end
			task.wait(Config.Gameplay.spawning.respawnSeconds)
		end
	end)

	task.spawn(function()
		while true do
			wanderStep(os.clock())
			task.wait(0.5)
		end
	end)
end

return AnimalService
