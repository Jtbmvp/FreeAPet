--!strict
-- Script. Put it with the server modules (ServerScriptService.Server.Phase18). It starts Phase 18 only when
-- Phase18Flags.runtime is on. In Studio only, two attributes on that folder start it without touching the flags;
-- the published game never reads them:
--   StudioBuild = true  everything: quests, fights, doors, migration, merchants (the development build for review)
--   StudioShops = true  only the four merchants
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local folder = script.Parent
local preview: { [string]: boolean }? = nil
if RunService:IsStudio() then
	if folder:GetAttribute("StudioBuild") == true then
		preview = { runtime = true, migration = true, quests = true, encounters = true, doors = true, shops = true, presentation = true }
	elseif folder:GetAttribute("StudioShops") == true then
		preview = { runtime = true, shops = true, presentation = true }
	end
end
if not (require(folder.Phase18Flags).runtime or preview) then return end

local names = require(folder.ClientMain).MODULES
local client = Instance.new("Folder")
client.Name = "Phase18Client"
for _, name in names do folder[name]:Clone().Parent = client end
client:SetAttribute("Modules", #names)
client.Parent = ReplicatedStorage
require(folder.Runtime).start(if preview then { flags = preview } else nil)
