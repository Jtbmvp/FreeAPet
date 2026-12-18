--!strict
-- ReplicatedStorage.TravelerShop.ShopData (2026-12-15): the ONE capsule shop shared by the story
-- NPCs (Fisherman, Thirsty Man, Ice Fisherman, ...). Every NPC opens the same shop; its stock grows as the player
-- helps them. Counts go to data.capsuleStock[id] (Basic Pet Capsules stay in data.capsules).
local D = {}

D.STOCK_KEY = "capsuleStock"
D.MAX_STOCK = 9999
D.SHOP_DISTANCE = 30
D.TITLE = "TRAVELER'S SHOP"

-- unlock: quest = that NpcQuests id was claimed ("done"); flag = data[key][field] == true
export type Unlock = { quest: string?, key: string?, field: string? }
export type Item = { id: string, name: string, price: number, blurb: string, hint: string, unlock: Unlock }

-- id = model name in ReplicatedStorage.Assets.Capsules. Capsules only differ in catch chance and look.
D.Items = {
	{ id = "QuickCapsule", name = "Quick Capsule", price = 150, blurb = "Red and white, built for speed.",
		hint = "Help the Fisherman at the Waterfall Lake", unlock = { quest = "Fisher" } },
	{ id = "LeafCapsule", name = "Nature Capsule", price = 400, blurb = "The only capsule that can catch Grimsaw's pet.",
		hint = "Ask the Fisherman about the Nature Capsule", unlock = { key = "fisherman", field = "natureTold" } },
	{ id = "TimerCapsule", name = "Timer Capsule", price = 250, blurb = "Ticks louder with every turn of the battle.",
		hint = "Help the Thirsty Man in the Desert", unlock = { quest = "Thirsty" } },
	{ id = "SandCapsule", name = "Desert Capsule", price = 400, blurb = "The only capsule that can catch Vera Dunecrest's pet.",
		hint = "Ask the Thirsty Man about the Desert Capsule", unlock = { key = "thirstyMan", field = "desertTold" } },
	{ id = "LastChanceCapsule", name = "Last Chance Capsule", price = 250, blurb = "For the final throw, when it really counts.",
		hint = "Help the Ice Fisherman at the Frozen Lake", unlock = { quest = "IceFisher" } },
	{ id = "FrostCapsule", name = "Frost Capsule", price = 400, blurb = "The only capsule that can catch Isolde Hailstrom's pet.",
		hint = "Ask the Ice Fisherman about the Frost Capsule", unlock = { key = "iceFisherman", field = "frostTold" } },
	{ id = "RoyalCapsule", name = "Royal Capsule", price = 400, blurb = "The only capsule that can catch Lord Casimir Vane's pet.",
		hint = "Ask the Old Man about the Royal Capsule", unlock = { key = "oldMan", field = "royalTold" } },
} :: { Item }

D.ById = {} :: { [string]: Item }
for _, item in D.Items do
	D.ById[item.id] = item
end

return D
