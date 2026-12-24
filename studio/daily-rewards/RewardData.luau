--!strict
-- DailyRewards.RewardData (MIDAS, 2026-11-29): 7-day streak calendar and the
-- lucky wheel. Shared by DailyRewardServer (decides) and DailyRewardClient (shows).
-- Currencies the game has: Cash (data.cash) and Pet Capsules (data.capsules);
-- no pets are given by these systems (pet prizes removed on 2026-11-29).
local RewardData = {}

RewardData.DAY_SECONDS = 24 * 60 * 60
RewardData.SAVE_DAILY = "dailyReward" -- { day = 0..7, lastClaim = unix }
RewardData.SAVE_WHEEL = "luckyWheel" -- { lastFree = unix, extra = n, total = n }

export type Prize = {
	cash: number?,
	capsules: number?,
	spins: number?, -- extra lucky wheel spins
}

-- Streak calendar. Claim once per 24 h; missing a whole day (48 h since the
-- last claim) restarts at day 1. After day 7 the cycle starts again at day 1.
RewardData.Days = {
	{ cash = 1000 },
	{ capsules = 1, spins = 1 },
	{ cash = 2500 },
	{ capsules = 2, spins = 1 },
	{ cash = 5000 },
	{ capsules = 3, spins = 1 },
	{ cash = 15000, capsules = 5 },
} :: { Prize }

export type Segment = {
	id: string,
	label: string, -- short text on the wheel
	name: string, -- text in the odds list
	icon: string, -- HudImages key
	color: Color3,
	weight: number, -- relative odds (they add up to 100, so weight = %)
	prize: Prize,
	big: boolean?, -- jackpot segment: bigger win sound and colour
}

-- Clockwise from the top, 45 degrees each. icon = key in Shared.Config.HudImages.
RewardData.Wheel = {
	{ id = "cash50", label = "$500", name = "$500 Cash", icon = "cash", color = Color3.fromHex("62D650"), weight = 22, prize = { cash = 500 } },
	{ id = "capsule1", label = "x1", name = "1 Capsule", icon = "capsule", color = Color3.fromHex("3A9CF5"), weight = 18, prize = { capsules = 1 } },
	{ id = "cash150", label = "$1.5K", name = "$1,500 Cash", icon = "cash", color = Color3.fromHex("FFD23C"), weight = 18, prize = { cash = 1500 } },
	{ id = "capsule2", label = "x2", name = "2 Capsules", icon = "capsule", color = Color3.fromHex("22D0DC"), weight = 12, prize = { capsules = 2 } },
	{ id = "cash400", label = "$4K", name = "$4,000 Cash", icon = "cash", color = Color3.fromHex("FF8A3C"), weight = 12, prize = { cash = 4000 } },
	{ id = "capsule3", label = "x3", name = "3 Capsules", icon = "capsule", color = Color3.fromHex("F06CBA"), weight = 8, prize = { capsules = 3 } },
	{ id = "cash750", label = "$7.5K", name = "$7,500 Cash", icon = "cash", color = Color3.fromHex("A06CF0"), weight = 7, prize = { cash = 7500 } },
	{ id = "capsule5", label = "x5", name = "5 Capsules", icon = "capsule", color = Color3.fromHex("F0625C"), weight = 3, prize = { capsules = 5 }, big = true },
} :: { Segment }

function RewardData.TotalWeight(): number
	local total = 0
	for _, segment in RewardData.Wheel do
		total += segment.weight
	end
	return total
end

-- Short text for a prize, e.g. "$250", "2 Capsules + 1 Spin", "$1500 + 5 Capsules".
function RewardData.Describe(prize: Prize): string
	local parts = {}
	if prize.cash then
		table.insert(parts, `${require(game:GetService("ReplicatedStorage").Shared.Format).Commas(prize.cash)}`)
	end
	if prize.capsules then
		table.insert(parts, `{prize.capsules} Capsule{if prize.capsules == 1 then "" else "s"}`)
	end
	if prize.spins then
		table.insert(parts, `{prize.spins} Spin{if prize.spins == 1 then "" else "s"}`)
	end
	return table.concat(parts, " + ")
end

function RewardData.Icon(prize: Prize): string -- HudImages key
	return if prize.capsules and not prize.cash then "capsule" else "cash"
end

return RewardData
