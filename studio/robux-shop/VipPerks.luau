--!strict
-- What a VIP sees on the client (2026-12-23): gold names in chat, and the lobby barrier letting them through.
-- Both follow the VIP attribute the server sets (BoostService). The barrier here is only the feel of it:
-- VipAreaService puts anybody without the pass back outside.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")
local Shop = require(ReplicatedStorage.Shared.Config.RobuxShop)

local VipPerks = {}

function VipPerks.Start()
	local player = Players.LocalPlayer
	TextChatService.OnIncomingMessage = function(message: TextChatMessage): TextChatMessageProperties?
		local source = message.TextSource
		local sender = source and Players:GetPlayerByUserId(source.UserId)
		if not sender or sender:GetAttribute("VIP") ~= true then
			return nil
		end
		local properties = Instance.new("TextChatMessageProperties")
		properties.PrefixText = `<font color="#{Shop.vip.chatColor}">{message.PrefixText}</font>`
		return properties
	end
	local function open(barrier: Instance)
		if barrier:IsA("BasePart") then
			barrier.CanCollide = player:GetAttribute("VIP") ~= true
		end
	end
	CollectionService:GetInstanceAddedSignal("VipBarrier"):Connect(open)
	local function all()
		for _, barrier in CollectionService:GetTagged("VipBarrier") do
			open(barrier)
		end
	end
	player:GetAttributeChangedSignal("VIP"):Connect(all)
	all()
end

return VipPerks
