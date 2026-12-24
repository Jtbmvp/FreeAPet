--!strict
-- The codes of the Store's Codes card. SERVER ONLY: a list in ReplicatedStorage could be read by any player.
-- To make a code work in the published game: live = true. While it is false the code works only in Studio.
-- To end one: put a date in `expires`, or live = false. Never reuse an old name: who used it cannot use it again.
-- Admins can also make codes, and turn these on or off, in the Admin panel (Codes): see GlobalCodes.
--   cash = Cash          capsules = how many Pet Capsules   spins = extra Lucky Wheel spins
--   capsuleType = which capsule, its save key in Shared.Combat.Capsules ("FrostCapsule"); left out = Basic
--   pet = a species id of Config.Species, petLevel = its level (left out = 1): one pet per code
--   potions = { "Cash30", "XP30", ... } ids of Shared.Config.RobuxShop.potions (timed ones only)
-- Names: capital letters and numbers, up to 24.
export type Code = {
	live: boolean,
	cash: number?,
	capsules: number?,
	capsuleType: string?,
	pet: string?,
	petLevel: number?,
	spins: number?,
	xp: number?, -- player XP
	potions: { string }?,
	expires: number?, -- unix time
}

local function endOf(year: number, month: number, day: number): number
	return DateTime.fromUniversalTime(year, month, day, 23, 59, 59).UnixTimestamp
end

return {
	-- The real names stay in the place only: this repository is public.
	EXAMPLE = { live = false, cash = 500, capsules = 3, spins = 1, xp = 100, potions = { "Cash30" }, expires = endOf(2027, 1, 6) },
} :: { [string]: Code }
