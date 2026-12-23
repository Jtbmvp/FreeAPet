--!strict
-- Phase 20 numerical rebalance (2026-12-23): every new number that both the server and the clients need.
-- Prices, quest rewards and stock are server only: Server.Phase18.MerchantCatalogues and QuestTuning.
-- Reasons, simulations and the numbers before: studio/phase20-balance/README.md in the repository.
-- PUBLISHED is the one switch. false = the published game keeps every number it had before; Studio always uses the new ones.
-- Profiles convert by themselves in both directions (ProfileMigration), so turning it off again is safe.
local RunService = game:GetService("RunService")

local Rebalance = {}
Rebalance.PUBLISHED = false -- the owner has not approved the new numbers for players yet
Rebalance.active = Rebalance.PUBLISHED or RunService:IsStudio()
Rebalance.version = 2 -- data.balanceVersion: how a pet's saved HP and EXP are measured

-- Balancing tiers. "Villain" is never shown: those pets are Mythic everywhere the player looks.
-- critical = base chance in %, resistance = share of a status effect's chance that is shrugged off.
Rebalance.rarity = {
	Common = { critical = 8, resistance = 0.02 }, Uncommon = { critical = 10, resistance = 0.04 },
	Rare = { critical = 12, resistance = 0.06 }, Epic = { critical = 14, resistance = 0.08 },
	Legendary = { critical = 16, resistance = 0.10 }, Mythic = { critical = 18, resistance = 0.12 },
	Villain = { critical = 19, resistance = 0.13 }, Exotic = { critical = 20, resistance = 0.14 },
	Ancient = { critical = 22, resistance = 0.16 }, Exclusive = { critical = 22, resistance = 0.16 },
} :: { [string]: { critical: number, resistance: number } }

-- Growth per level, as a share of the level 1 value. Defence does not grow: its effect is a percentage.
Rebalance.growth = { hp = 0.013, attack = 0.002, defense = 0 }
Rebalance.pivot = 100 -- damage = attack x power% x 100 / (100 + defence)

-- Level 1 numbers, fitted by letting every pet fight every other one (own abilities, level 15) until each won as often
-- as its rarity should. A strong move set therefore has less HP, and a weak one more. cash = its share of the income.
Rebalance.species = {
	-- Common
	CobbleRat = { hp = 238, attack = 68, defense = 20, cash = 0.95 },
	AcornSquirrel = { hp = 257, attack = 67, defense = 21, cash = 0.97 },
	Glimmouse = { hp = 210, attack = 66, defense = 23, cash = 0.98 },
	Spoutle = { hp = 215, attack = 62, defense = 25, cash = 1.00 },
	RunningCactus = { hp = 234, attack = 62, defense = 28, cash = 1.02 },
	Tusklet = { hp = 302, attack = 59, defense = 29, cash = 1.03 },
	Plazadillo = { hp = 243, attack = 56, defense = 31, cash = 1.05 },
	-- Uncommon
	NightCrow = { hp = 244, attack = 64, defense = 21, cash = 0.95 },
	BallScorpion = { hp = 235, attack = 59, defense = 30, cash = 0.98 },
	SnowHorn = { hp = 208, attack = 58, defense = 29, cash = 1.02 },
	HoppingMushroom = { hp = 288, attack = 53, defense = 27, cash = 1.05 },
	-- Rare
	AshenHound = { hp = 243, attack = 60, defense = 25, cash = 0.95 },
	FrostClaw = { hp = 230, attack = 58, defense = 29, cash = 0.98 },
	BranchDeer = { hp = 260, attack = 57, defense = 28, cash = 1.02 },
	SunCamel = { hp = 273, attack = 53, defense = 31, cash = 1.05 },
	-- Epic
	EmeraldMantis = { hp = 276, attack = 59, defense = 24, cash = 0.95 },
	DreadOwl = { hp = 320, attack = 58, defense = 26, cash = 0.98 },
	EmberLizard = { hp = 221, attack = 57, defense = 27, cash = 1.02 },
	SilverwardBear = { hp = 250, attack = 49, defense = 36, cash = 1.05 },
	-- Legendary
	SaberTooth = { hp = 261, attack = 60, defense = 27, cash = 0.95 },
	PhantomSteed = { hp = 267, attack = 57, defense = 30, cash = 0.98 },
	SpiritWolf = { hp = 313, attack = 57, defense = 28, cash = 1.02 },
	SandWyrm = { hp = 272, attack = 54, defense = 35, cash = 1.05 },
	-- Mythic
	RuinedDragon = { hp = 249, attack = 54, defense = 35, cash = 0.95 },
	MoonKitsune = { hp = 306, attack = 52, defense = 30, cash = 0.98 },
	EclipseSphinx = { hp = 260, attack = 51, defense = 37, cash = 1.02 },
	Valkyra = { hp = 320, attack = 50, defense = 34, cash = 1.05 },
	-- Villain (the four guardians when owned; shown as Mythic)
	CursedJester = { hp = 264, attack = 69, defense = 28, cash = 0.95 },
	Carnivex = { hp = 271, attack = 67, defense = 33, cash = 0.98 },
	Pharaodile = { hp = 313, attack = 63, defense = 40, cash = 1.02 },
	SnowGolem = { hp = 307, attack = 60, defense = 46, cash = 1.05 },
	-- Exotic
	MirageDjinn = { hp = 361, attack = 58, defense = 30, cash = 0.95 },
	Vespernox = { hp = 267, attack = 57, defense = 34, cash = 0.98 },
	Behemoth = { hp = 333, attack = 52, defense = 46, cash = 1.02 },
	TwilightGolem = { hp = 317, attack = 51, defense = 46, cash = 1.05 },
	-- Ancient
	AnubisSovereign = { hp = 310, attack = 52, defense = 38, cash = 0.95 },
	Oblivion = { hp = 313, attack = 51, defense = 34, cash = 0.98 },
	FallenGargoyle = { hp = 423, attack = 47, defense = 49, cash = 1.02 },
	ElderTreeSeraph = { hp = 334, attack = 46, defense = 42, cash = 1.05 },
	-- Exclusive
	Krampus = { hp = 320, attack = 50, defense = 38, cash = 1.00 },
} :: { [string]: { hp: number, attack: number, defense: number, cash: number } }

-- Pet EXP: need = (base + linear x level + quadratic x (level - 1)^2) x rarity. The level cap stays at 30.
Rebalance.petXp = {
	base = 20, linear = 15, quadratic = 4,
	rarity = { Common = 1, Uncommon = 1.1, Rare = 1.25, Epic = 1.4, Legendary = 1.6, Mythic = 1.85, Villain = 1.95,
		Exotic = 2.1, Ancient = 2.5, Exclusive = 2.5 } :: { [string]: number },
}

-- What a battle pays. level and tier are the wild pet's; difficulty = its Power against the strongest pet that fought.
Rebalance.battle = {
	cash = { base = 30, perLevel = 4 },
	petXp = { base = 10, perLevel = 6 },
	playerXp = { base = 20, perLevel = 5 },
	cashTier = { Common = 1, Uncommon = 1.1, Rare = 1.25, Epic = 1.45, Legendary = 1.7, Mythic = 2, Villain = 2.5,
		Exotic = 2.3, Ancient = 2.75, Exclusive = 2.75 } :: { [string]: number },
	xpTier = { Common = 1, Uncommon = 1.05, Rare = 1.15, Epic = 1.25, Legendary = 1.4, Mythic = 1.55, Villain = 1.75,
		Exotic = 1.7, Ancient = 1.9, Exclusive = 1.9 } :: { [string]: number },
	easiest = 0.6, hardest = 1.4, -- limits of the difficulty factor
	capture = { cash = 0.4, petXp = 0.5, playerXp = 0.7 }, -- a capture gives the pet and this share of a victory
}

-- Cash per second of a pet at home = biome x rarity x species x (1 + perLevel x (level - 1)).
Rebalance.economy = {
	biomes = { Forest = 0.02, Desert = 0.023, Ice = 0.026, Kingdom = 0.029 } :: { [string]: number },
	starter = 0.02, -- pets without a biome
	rarities = { Common = 1, Uncommon = 1.3, Rare = 1.7, Epic = 2.2, Legendary = 2.8, Mythic = 3.5, Exotic = 4.4, Ancient = 5.5 } :: { [string]: number },
	perLevel = 0.03,
	offlinePercent = 0.25, offlineHours = 8,
}

-- Selling a pet: rarity + perLevel x (level - 1).
Rebalance.sell = {
	rarity = { Common = 15, Uncommon = 30, Rare = 70, Epic = 150, Legendary = 320, Mythic = 650, Exotic = 1200, Ancient = 2500, Exclusive = 2500 } :: { [string]: number },
	perLevel = 3,
}
Rebalance.basicCapsulePrice = 40

function Rebalance.tier(species: any): string
	return if species.villainOnly then "Villain" else species.rarity
end

-- An ability's own critical chance: its tier decides, a precise or a clumsy move keeps part of its character.
function Rebalance.critical(species: any, damage: number, written: number): number
	if not Rebalance.active or damage <= 0 then return written end
	return math.clamp(math.round(Rebalance.rarity[Rebalance.tier(species)].critical + (written - 14) * 0.6), 1, 45)
end

return Rebalance
