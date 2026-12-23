--!strict
-- What everybody sees of a VIP (2026-12-23): a gold name in chat. Follows the VIP attribute the server sets
-- (BoostService).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")
local Shop = require(ReplicatedStorage.Shared.Config.RobuxShop)

local VipPerks = {}

function VipPerks.Start()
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
end

return VipPerks
