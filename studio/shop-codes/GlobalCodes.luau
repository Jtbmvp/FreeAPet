--!strict
-- The codes admins make in the Admin panel (2026-12-23): one list for every server of the game, kept in a data store.
-- A change is written once, then told to the other servers (MessagingService); each server also reads the list again
-- every few minutes, in case a message is lost. Studio has its own list: testing never touches the published game's.
-- A code here wins over one with the same name in CodeList.
local DataStoreService = game:GetService("DataStoreService")
local MessagingService = game:GetService("MessagingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Capsules = require(ReplicatedStorage.Shared.Combat.Capsules)
local Config = require(ReplicatedStorage.Shared.Config)
local Shop = require(ReplicatedStorage.Shared.Config.RobuxShop)
local CodeList = require(script.Parent.CodeList)

export type Code = CodeList.Code

local GlobalCodes = {}
local STORE = if RunService:IsStudio() then "GlobalCodes_Studio" else "GlobalCodes"
local KEY, TOPIC = "all", "GlobalCodes"
local REFRESH = 300
local MAX_CODES = 100
GlobalCodes.LIMITS = { cash = 100_000_000, capsules = 1000, spins = 100, xp = 100_000 } :: { [string]: number }
GlobalCodes.MAX_NAME = 24
GlobalCodes.MAX_DAYS = 365

local store: DataStore? = nil
local codes: { [string]: Code } = {}
local loaded = false
local started = false
local failing = false -- say it once, not at every try

function GlobalCodes.CleanName(text: unknown): string?
	if type(text) ~= "string" or #text > 64 then
		return nil
	end
	local name = string.upper((text:gsub("%s", "")))
	return if #name >= 3 and #name <= GlobalCodes.MAX_NAME and name:match("^[%u%d]+$") then name else nil
end

-- Only capsules that can be used: those of a biome the game does not have yet are left out.
function GlobalCodes.CapsuleOk(storage: unknown): boolean
	local entry = type(storage) == "string" and Capsules.byId[Capsules.legacy[storage]]
	return if entry then entry.biome == nil or (Config.Biomes :: any)[entry.biome] ~= nil else false
end

-- A clean copy with only known fields inside their limits; nil and the reason when something is wrong.
function GlobalCodes.Check(raw: unknown): (Code?, string)
	if type(raw) ~= "table" then
		return nil, "Invalid code."
	end
	local from = raw :: any
	local code: any = { live = from.live == true }
	local any = false
	for field, max in GlobalCodes.LIMITS do
		local n = from[field]
		if n ~= nil and n ~= 0 then
			if type(n) ~= "number" or n % 1 ~= 0 or n < 0 or n > max then
				return nil, `{field}: a whole number up to {max}.`
			end
			code[field] = n
			any = true
		end
	end
	if code.capsules and from.capsuleType ~= nil and from.capsuleType ~= "PetCapsule" then
		if not GlobalCodes.CapsuleOk(from.capsuleType) then
			return nil, "Unknown capsule."
		end
		code.capsuleType = from.capsuleType
	end
	if from.pet ~= nil then
		if type(from.pet) ~= "string" or not Config.Species[from.pet] then
			return nil, "Unknown pet."
		end
		local level, max = if from.petLevel == nil then 1 else from.petLevel, Config.Progression.pet.maxLevel
		if type(level) ~= "number" or level % 1 ~= 0 or level < 1 or level > max then
			return nil, `Pet level: 1 to {max}.`
		end
		code.pet, code.petLevel = from.pet, level
		any = true
	end
	if from.potions ~= nil then
		if type(from.potions) ~= "table" or #from.potions > #Shop.kinds then
			return nil, "Invalid potions."
		end
		local list = {}
		for _, id in from.potions do
			local potion = Shop.PotionById(id)
			if not potion or not potion.minutes then
				return nil, "Unknown potion."
			end
			table.insert(list, potion.id)
		end
		if #list > 0 then
			code.potions = list
			any = true
		end
	end
	if from.expires ~= nil then
		if type(from.expires) ~= "number" or from.expires % 1 ~= 0 or from.expires < 0 then
			return nil, "Invalid end date."
		end
		code.expires = from.expires
	end
	if not any then
		return nil, "Give the code at least one reward."
	end
	return code, ""
end

local function read(raw: unknown)
	local clean = {}
	for name, saved in if type(raw) == "table" then raw :: any else {} do
		local code = GlobalCodes.Check(saved)
		if code and GlobalCodes.CleanName(name) == name then
			clean[name] = code
		end
	end
	codes, loaded = clean, true
end

local function load(): boolean
	local ok, result = pcall(function()
		store = store or DataStoreService:GetDataStore(STORE)
		local options = Instance.new("DataStoreGetOptions")
		options.UseCache = false -- another server may have just changed it
		return ((store :: DataStore):GetAsync(KEY, options))
	end)
	if ok then
		failing = false
		read(result)
	elseif not failing then
		failing = true
		warn(`[GlobalCodes] could not read the list: {result}`)
	end
	return ok
end

-- false until the list was read once: an unknown code may just not have arrived yet
function GlobalCodes.Ready(): boolean
	return loaded
end

function GlobalCodes.All(): { [string]: Code }
	return codes
end

-- Yields. nil removes the code. Only this name changes: two admins cannot undo each other's codes.
function GlobalCodes.Set(name: string, code: Code?): (boolean, string)
	local full = false
	local ok, result = pcall(function()
		store = store or DataStoreService:GetDataStore(STORE)
		return ((store :: DataStore):UpdateAsync(KEY, function(old: any)
			local all = if type(old) == "table" then old else {}
			local count = 0
			for _ in all do
				count += 1
			end
			full = code ~= nil and all[name] == nil and count >= MAX_CODES
			if full then
				return nil
			end
			all[name] = code
			return all
		end))
	end)
	if full then
		return false, `There are already {MAX_CODES} codes. Delete one first.`
	elseif not ok then
		warn(`[GlobalCodes] could not save {name}: {result}`)
		return false, "Roblox could not save it. Try again in a moment."
	end
	read(result)
	task.spawn(function()
		pcall(function()
			MessagingService:PublishAsync(TOPIC, game.JobId)
		end)
	end)
	return true, ""
end

function GlobalCodes.Start()
	if started then
		return
	end
	started = true
	task.spawn(function()
		local retry = 15
		while true do
			if load() then
				retry = 15
				task.wait(REFRESH)
			else
				task.wait(retry)
				retry = math.min(retry * 2, 60)
			end
		end
	end)
	task.spawn(function()
		pcall(function()
			MessagingService:SubscribeAsync(TOPIC, function(message)
				if message.Data ~= game.JobId then
					load()
				end
			end)
		end)
	end)
end

return GlobalCodes
