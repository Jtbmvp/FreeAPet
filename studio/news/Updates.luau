--!strict
-- What the News window shows, newest first. To add an update, copy one entry to the top and change it.
--   title, version  the banner                      grad      a Theme.Grad name: the banner's colour
--   image           banner and big picture on top   icon      a HudImages key, drawn over the image (optional)
--   headline, text  under "Update Log:"             scene     the second picture (optional)
--   limited         { text, items = { { icon, name, rarity } } } (optional): the "Limited Presents" part
-- demo = true: sample text, shown in Studio only. Players never see it: remove `demo` when the text is real.
export type Present = { icon: string, name: string, rarity: string }
export type Update = {
	title: string, version: string, grad: string, image: string, icon: string?,
	headline: string, text: string, scene: string?,
	limited: { text: string, items: { Present } }?,
	demo: boolean?,
}

-- Pictures of the real map (the ones Travel uses).
local PHOTO = {
	Lobby = "rbxassetid://75086525481803",
	Forest = "rbxassetid://92684221034865",
	Desert = "rbxassetid://120467334869715",
	Ice = "rbxassetid://71532255837113",
	Kingdom = "rbxassetid://129186649740639",
}

local Updates: { Update } = {
	{
		title = "Krampus Awakening", version = "v1.6.0", grad = "Red", image = PHOTO.Ice, icon = "krampus", demo = true,
		headline = "Krampus is awake!",
		text = "Something is moving under the snow. Gather your strongest pets, call your friends and face Krampus together before the holidays end.",
		scene = PHOTO.Lobby,
		limited = {
			text = "Beat Krampus during the event to win presents that will not come back after Christmas.",
			items = {
				{ icon = "krampus", name = "Krampus Pet", rarity = "Ancient" },
				{ icon = "naughty", name = "Naughty Title", rarity = "Mythic" },
				{ icon = "gift", name = "Holiday Gift", rarity = "Epic" },
				{ icon = "cash", name = "Event Cash", rarity = "Uncommon" },
			},
		},
	},
	{
		title = "Tournaments", version = "v1.5.0", grad = "Gold", image = PHOTO.Kingdom, icon = "pvpTournament", demo = true,
		headline = "A new champion every two hours",
		text = "Sign up at the portal in the lobby. Win your matches, climb the bracket and take the crown in front of the whole server.",
		scene = PHOTO.Lobby,
		limited = {
			text = "The first champions get something to remember it by.",
			items = {
				{ icon = "pvpCrown", name = "Champion Crown", rarity = "Legendary" },
				{ icon = "pvpStreak", name = "Win Streak", rarity = "Epic" },
				{ icon = "trophy", name = "First Trophy", rarity = "Mythic" },
			},
		},
	},
	{
		title = "Biome Merchants", version = "v1.4.0", grad = "Orange", image = PHOTO.Desert, icon = "shop", demo = true,
		headline = "Four shops, four keepers",
		text = "GnomBert, Zahir, Mori and Sebastian opened their doors. Every biome has its own shelves, and the stock changes every two hours.",
		scene = PHOTO.Forest,
		limited = {
			text = "Some capsules are on the shelf for one restock only.",
			items = {
				{ icon = "capsule", name = "Royal Capsule", rarity = "Mythic" },
				{ icon = "capsule", name = "Master Capsule", rarity = "Ancient" },
			},
		},
	},
	{
		title = "Lucky Forest", version = "v1.3.0", grad = "Green", image = PHOTO.Forest, icon = "luckClover", demo = true,
		headline = "Luck is in the air",
		text = "Server Luck raises the chance of rare pets for everybody in the server at the same time.",
		scene = PHOTO.Desert,
		limited = {
			text = "Look for the glowing clover next to the Shop button.",
			items = {
				{ icon = "luckClover4", name = "Server Luck", rarity = "Rare" },
				{ icon = "luckPotion", name = "Luck Potion", rarity = "Epic" },
			},
		},
	},
	{
		title = "Trading Plaza", version = "v1.2.0", grad = "Purple", image = PHOTO.Lobby, icon = "trade", demo = true,
		headline = "Swap pets with your friends",
		text = "Pick a player, put your pets on the table and agree on the deal. Both sides must accept before anything changes hands.",
		scene = PHOTO.Kingdom,
	},
	{
		title = "Frozen Tundra", version = "v1.1.0", grad = "Blue", image = PHOTO.Ice, icon = "frostCrystal", demo = true,
		headline = "A new biome under the ice",
		text = "Snow without tracks, an igloo with its door open and cliffs of blue ice. New pets are hiding there.",
		scene = PHOTO.Ice,
	},
	{
		title = "Daily Rewards", version = "v1.0.5", grad = "Pink", image = PHOTO.Desert, icon = "calendar", demo = true,
		headline = "Come back every day",
		text = "Seven days of rewards and a free spin of the Lucky Wheel, every single day.",
		scene = PHOTO.Lobby,
	},
	{
		title = "Pet Battles", version = "v1.0.0", grad = "Cyan", image = PHOTO.Forest, icon = "pets", demo = true,
		headline = "Welcome!",
		text = "Free a pet, build your base and explore four biomes full of wild friends.",
		scene = PHOTO.Forest,
	},
}

return Updates
