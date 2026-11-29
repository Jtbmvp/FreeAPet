--!strict
-- DailyRewards.RewardData (MIDAS, 2026-11-29): 7-day streak calendar and the
-- lucky wheel. Shared by DailyRewardServer (decides) and DailyRewardClient (shows).
-- Currencies the game has: Cash (data.cash) and Pet Capsules (data.capsules);
-- pets are given through the normal pet system (wild species of that rarity).
local RewardData = {}

RewardData.DAY_SECONDS = 24 * 60 * 60
RewardData.SAVE_DAILY = "dailyReward" -- { day = 0..7, lastClaim = unix }
RewardData.SAVE_WHEEL = "luckyWheel" -- { lastFree = unix, extra = n, total = n }

export type Prize = {
	cash: number?,
	capsules: number?,
	spins: number?, -- extra lucky wheel spins
	pet: string?, -- rarity of a random wild species ("Common" | "Uncommon" | "Rare")
}

-- Streak calendar. Claim once per 24 h; missing a whole day (48 h since the
-- last claim) restarts at day 1. After day 7 the cycle starts again at day 1.
RewardData.Days = {
	{ cash = 100 },
	{ capsules = 1, spins = 1 },
	{ cash = 250 },
	{ capsules = 2, spins = 1 },
	{ cash = 500 },
	{ capsules = 3, spins = 1 },
	{ pet = "Rare", cash = 1000 },
} :: { Prize }

export type Segment = {
	id: string,
	label: string,
	icon: string,
	color: Color3,
	weight: number, -- relative odds (they add up to 100, so weight = %)
	prize: Prize,
}

-- Clockwise from the top, 45 degrees each.
RewardData.Wheel = {
	{ id = "cash50", label = "$50", icon = "💵", color = Color3.fromHex("5FBF10"), weight = 25, prize = { cash = 50 } },
	{ id = "capsule1", label = "1 Capsule", icon = "🔮", color = Color3.fromHex("3A9CF5"), weight = 18, prize = { capsules = 1 } },
	{ id = "cash150", label = "$150", icon = "💵", color = Color3.fromHex("44B944"), weight = 20, prize = { cash = 150 } },
	{ id = "petCommon", label = "Common Pet", icon = "🐾", color = Color3.fromHex("8C8D91"), weight = 10, prize = { pet = "Common" } },
	{ id = "cash400", label = "$400", icon = "💰", color = Color3.fromHex("F7962B"), weight = 10, prize = { cash = 400 } },
	{ id = "capsule3", label = "3 Capsules", icon = "🔮", color = Color3.fromHex("2787E0"), weight = 8, prize = { capsules = 3 } },
	{ id = "petUncommon", label = "Uncommon Pet", icon = "🐾", color = Color3.fromHex("A06CF0"), weight = 6, prize = { pet = "Uncommon" } },
	{ id = "petRare", label = "RARE PET", icon = "⭐", color = Color3.fromHex("F0AA1C"), weight = 3, prize = { pet = "Rare" } },
} :: { Segment }

function RewardData.TotalWeight(): number
	local total = 0
	for _, segment in RewardData.Wheel do
		total += segment.weight
	end
	return total
end

-- Short text for a prize, e.g. "$250", "2 Capsules + 1 Spin", "Rare Pet + $1000".
function RewardData.Describe(prize: Prize): string
	local parts = {}
	if prize.pet then
		table.insert(parts, `{prize.pet} Pet`)
	end
	if prize.cash then
		table.insert(parts, `${prize.cash}`)
	end
	if prize.capsules then
		table.insert(parts, `{prize.capsules} Capsule{if prize.capsules == 1 then "" else "s"}`)
	end
	if prize.spins then
		table.insert(parts, `{prize.spins} Spin{if prize.spins == 1 then "" else "s"}`)
	end
	return table.concat(parts, " + ")
end

function RewardData.Icon(prize: Prize): string
	if prize.pet then
		return if prize.pet == "Rare" then "⭐" else "🐾"
	elseif prize.capsules then
		return "🔮"
	elseif prize.cash and prize.cash >= 400 then
		return "💰"
	end
	return "💵"
end

return RewardData
