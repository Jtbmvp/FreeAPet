--!strict
-- ReplicatedStorage.NpcPortraits: the portrait of each NPC (head and shoulders, transparent, 512x512), made
-- from the NPC's own model. The files are in assets/npc-portraits, one PNG per name below.
-- An empty id means "not uploaded yet": the dialogue then shows no portrait and the Quests panel its old icon.
local Portraits = {}

Portraits.Images = {
	["Fisherman"] = "rbxassetid://125024459274138",
	["Thirsty Man"] = "rbxassetid://124322953598255",
	["Ice Fisherman"] = "rbxassetid://104681987803664",
	["Old Man"] = "rbxassetid://71330086376724",
	["GnomBert"] = "rbxassetid://134065327099518",
	["Zahir"] = "rbxassetid://115647118772754",
	["Mori"] = "rbxassetid://132890022300709",
	["Sebastian"] = "rbxassetid://127714445436375",
	["Bram"] = "rbxassetid://138344364190946",
	["Old Mummy"] = "rbxassetid://88777647200551",
	["Mr. Frost"] = "rbxassetid://106479600028305",
	["Sir Gareth"] = "rbxassetid://117498757317572",
} :: { [string]: string }

-- Model names in Workspace that differ from the NPC's name.
local MODELS: { [string]: string } = { Gui = "Fisherman", FisherMan = "Ice Fisherman", OldMan = "Old Man", ["Thirsty Man"] = "Thirsty Man" }
-- The villains are all called QuestNpc: the interior they stand in tells who it is.
local INTERIORS: { [string]: string } = { CabinInterior = "Bram", PyramidInterior = "Old Mummy", IglooInterior = "Mr. Frost", CastleInterior = "Sir Gareth" }

-- The image of an NPC by name, or nil when there is none.
function Portraits.of(name: string?): string?
	local id = if name then Portraits.Images[name] else nil
	return if id and id ~= "" then id else nil
end

-- Which NPC a model is, or nil for anybody else.
function Portraits.nameOf(model: Instance): string?
	local merchant = model:GetAttribute("MerchantId")
	if typeof(merchant) == "string" then return merchant end
	if model.Name == "QuestNpc" then return if model.Parent then INTERIORS[model.Parent.Name] else nil end
	return MODELS[model.Name]
end

return Portraits
