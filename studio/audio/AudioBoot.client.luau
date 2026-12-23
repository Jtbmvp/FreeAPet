--!strict
-- LocalScript for StarterPlayerScripts. Does nothing while AudioFlags.runtime is off. In Studio only, StudioAudio = true
-- on ReplicatedStorage.Shared.Audio switches on what needs no change in anybody's script: the quest and merchant
-- sounds and the island ambience. IslandMusic stays the one music player, and battles keep Claude 1's sounds.
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local folder = shared:WaitForChild("Audio", 30)
if folder then
	local Start = require(folder:WaitForChild("AudioStart") :: any) :: any
	local studio = game:GetService("RunService"):IsStudio() and folder:GetAttribute("StudioAudio") == true
	Start.start(if studio then { runtime = true, ambience = true } else nil)
end
