--!strict
-- LocalScript for StarterPlayerScripts. Waits quietly: nothing arrives here while Phase 18 is switched off.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local NAME = "Phase18Client"

local function start(folder: Instance)
	while #folder:GetChildren() < (folder:GetAttribute("Modules") or math.huge) do task.wait(0.1) end
	local ClientMain = require(folder:FindFirstChild("ClientMain") :: any) :: any
	local ShopScene = require(folder:FindFirstChild("ShopScene") :: any) :: any
	ClientMain.start(ShopScene.new())
end

local folder = ReplicatedStorage:FindFirstChild(NAME)
if folder then
	start(folder)
else
	local connection: RBXScriptConnection
	connection = ReplicatedStorage.ChildAdded:Connect(function(child)
		if child.Name ~= NAME then return end
		connection:Disconnect()
		start(child)
	end)
end
