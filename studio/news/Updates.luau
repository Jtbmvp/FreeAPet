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
		title = "Released", version = "v1.0.0", grad = "Green", image = PHOTO.Forest, icon = "pets", demo = true,
		headline = "Pet Battles is out now!",
		text = "Free a pet, build your base and explore four biomes full of wild friends. Thank you for playing!",
		scene = PHOTO.Kingdom,
	},
}

return Updates
