--!strict
-- Everything the Store sells for Robux besides Server Luck and the Daily Bundle (2026-12-23):
-- the VIP pass, the 2x potions, the Starter Pack and the capsules of the Traveler's Shop.
-- The ONLY place with these IDs. Timed potions, the pack and capsules are developer products (they can
-- be bought again); VIP and the Lifetime potions are game passes.
-- An id of 0 means "not created yet": the item is listed but cannot be bought.
local HudImages = require(script.Parent.HudImages)
local RobuxShop = {}

export type Potion = {
	id: string, -- key of data.robuxShop.potions; also the Store slot id
	kind: string, -- Cash | Catch | XP
	label: string,
	minutes: number?, -- nil = Lifetime
	robux: number,
	productId: number?, -- timed
	passId: number?, -- Lifetime
	icon: string, -- uploaded image, "" = use the kind's fallback icon
}
export type Kind = { id: string, name: string, desc: string, color: string, c1: string, c2: string, fallback: string }

RobuxShop.saveKey = "robuxShop" -- in the player's profile
RobuxShop.boost = 2 -- every potion doubles

RobuxShop.vip = {
	id = "VIP",
	name = "VIP",
	robux = 299,
	passId = 2130289436,
	icon = "rbxassetid://119254405885842",
	cash = 1.1, -- applied after the 2x
	xp = 1.1, -- pet EXP, applied after the 2x
	petSlots = 10, -- on top of Progression.petLimit; never the team limit
	capsule = "MasterCapsule", -- one, once per account (BoostService)
	chatColor = "FFD23C",
}

-- Free Cash boosts, in percent (approved by the owner, 2026-12-23): Roblox friends in the same server, and
-- Roblox Plus subscribers. They add up with each other and come after the 2x and VIP.
RobuxShop.social = { friend = 5, friendMax = 25, plus = 10 }

RobuxShop.kinds = {
	{ id = "Cash", name = "2x Cash", desc = "Doubles all the Cash you earn.", color = "8CFF6A", c1 = "A6F08A", c2 = "2FA84F", fallback = "cash" },
	{ id = "Catch", name = "2x Catch", desc = "Doubles your catch chance, up to the maximum.", color = "6FF3E4", c1 = "7FF0E2", c2 = "17909A", fallback = "pets" },
	{ id = "XP", name = "2x XP", desc = "Doubles the XP your pets earn.", color = "E08CFF", c1 = "D59BFF", c2 = "7A35D6", fallback = "research" },
} :: { Kind }

RobuxShop.potions = {
	{ id = "Cash30", kind = "Cash", label = "30 min", minutes = 30, robux = 49, productId = 3750349066, icon = "rbxassetid://89195001168214" },
	{ id = "Cash60", kind = "Cash", label = "1 h", minutes = 60, robux = 89, productId = 3750349069, icon = "rbxassetid://76745564876868" },
	{ id = "Cash90", kind = "Cash", label = "90 min", minutes = 90, robux = 119, productId = 3750349075, icon = "rbxassetid://87563778359840" },
	{ id = "CashLifetime", kind = "Cash", label = "Lifetime", robux = 499, passId = 2129935919, icon = "rbxassetid://84118666630548" },

	{ id = "Catch30", kind = "Catch", label = "30 min", minutes = 30, robux = 49, productId = 3750349079, icon = "rbxassetid://115665549406903" },
	{ id = "Catch60", kind = "Catch", label = "1 h", minutes = 60, robux = 89, productId = 3750349083, icon = "rbxassetid://137741096264767" },
	{ id = "Catch90", kind = "Catch", label = "90 min", minutes = 90, robux = 119, productId = 3750349089, icon = "rbxassetid://97924849327715" },
	{ id = "CatchLifetime", kind = "Catch", label = "Lifetime", robux = 499, passId = 2129411054, icon = "rbxassetid://108003619130769" },

	{ id = "XP30", kind = "XP", label = "30 min", minutes = 30, robux = 49, productId = 3750349091, icon = "rbxassetid://109969461149268" },
	{ id = "XP60", kind = "XP", label = "1 h", minutes = 60, robux = 89, productId = 3750349094, icon = "rbxassetid://85428358383010" },
	{ id = "XP90", kind = "XP", label = "90 min", minutes = 90, robux = 119, productId = 3750349096, icon = "rbxassetid://102373235708293" },
	{ id = "XPLifetime", kind = "XP", label = "Lifetime", robux = 499, passId = 2128651195, icon = "rbxassetid://127528105024279" },
} :: { Potion }

-- once per account
RobuxShop.starter = {
	id = "StarterPack",
	name = "Starter Pack",
	robux = 29,
	was = 200, -- shown struck through, chosen by the owner (2026-12-23). The pack was never sold at 200 (it was 99): settle before publishing
	productId = 3750349099,
	speciesId = "EmeraldMantis",
	petLevel = 1,
	capsules = 10, -- Basic
	potion = "XP30",
}

-- Capsules sold by the Traveler's Shop and the four merchants: saved id (Combat.Capsules `storage`) -> product.
-- One capsule per purchase. The last six are sold by the merchants only.
RobuxShop.capsules = {
	QuickCapsule = { robux = 15, productId = 3750349102 },
	TimerCapsule = { robux = 25, productId = 3750349104 },
	LastChanceCapsule = { robux = 25, productId = 3750349106 },
	LeafCapsule = { robux = 49, productId = 3750349110 },
	SandCapsule = { robux = 49, productId = 3750349115 },
	FrostCapsule = { robux = 49, productId = 3750349120 },
	RoyalCapsule = { robux = 49, productId = 3750349122 },
	PetCapsule = { robux = 5, productId = 3750997507 }, -- Basic
	EnergyCapsule = { robux = 25, productId = 3750997784 },
	UltraCapsule = { robux = 29, productId = 3750997795 },
	ComboCapsule = { robux = 35, productId = 3750997801 },
	CriticalCapsule = { robux = 39, productId = 3750997811 },
	MasterCapsule = { robux = 199, productId = 3750997821 },
} :: { [string]: { robux: number, productId: number } }

local potionById: { [string]: Potion } = {}
local kindById: { [string]: Kind } = {}
local products: { [number]: { type: string, id: string } } = {}
local passes: { [number]: string } = {}
for _, kind in RobuxShop.kinds do
	kindById[kind.id] = kind
end
local function addProduct(id: number?, type: string, key: string)
	if id and id ~= 0 then
		assert(not products[id], "duplicated product id")
		products[id] = { type = type, id = key }
	end
end
for _, potion in RobuxShop.potions do
	potionById[potion.id] = potion
	addProduct(potion.productId, "potion", potion.id)
	if potion.passId and potion.passId ~= 0 then
		passes[potion.passId] = potion.id
	end
end
addProduct(RobuxShop.starter.productId, "starter", RobuxShop.starter.id)
for id, capsule in RobuxShop.capsules do
	addProduct(capsule.productId, "capsule", id)
end
if RobuxShop.vip.passId ~= 0 then
	passes[RobuxShop.vip.passId] = RobuxShop.vip.id
end

function RobuxShop.PotionById(id: unknown): Potion?
	return if type(id) == "string" then potionById[id] else nil
end

-- the uploaded picture, or the pack icon of its kind while there is none
function RobuxShop.Icon(potion: Potion): string
	return if potion.icon ~= "" then potion.icon else (HudImages :: any)[kindById[potion.kind].fallback] or ""
end

function RobuxShop.KindById(id: string): Kind?
	return kindById[id]
end

-- { type = "potion" | "starter" | "capsule", id } or nil when the product is not from this file
function RobuxShop.ForProduct(productId: number): { type: string, id: string }?
	return products[productId]
end

-- pass id -> "VIP" | potion id
RobuxShop.passes = passes

-- player attributes the server publishes: VIP = true; Boost_<kind> = server time it ends, or -1 = Lifetime;
-- Potion_<id> = how many are in the inventory; CashBoost = the current Cash multiplier;
-- FriendBoostPercent / PlusBoostPercent = the two free Cash boosts
function RobuxShop.BoostAttribute(kind: string): string
	return "Boost_" .. kind
end

return RobuxShop
