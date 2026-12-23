--!nonstrict
-- CLIENT. play(cue, owner?) uses the shared audio system (ReplicatedStorage.Shared.Audio, Phase 10) while it runs.
-- False = it is not running: the caller plays its own sound, or nothing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Cue = {}
local function current()
	local shared = ReplicatedStorage:FindFirstChild("Shared")
	local folder = shared and shared:FindFirstChild("Audio")
	local module = folder and folder:FindFirstChild("Audio")
	return module and require(module).current
end
function Cue.play(id: string, owner: string?): boolean
	local audio = current()
	if not audio then return false end
	audio:PlaySound(id, { owner = owner })
	return true
end
-- What to play between two tracker lists: "update", "complete" or nil. The first list is never news.
-- NpcQuestClient already sounds when a quest is accepted, when a stage ends and when it is ready to hand in, so this
-- adds only what it cannot hear: a find inside a stage, and the reward.
function Cue.questNews(before: { any }?, now: { any }): string?
	if not before then return nil end
	local old, news = {}, nil
	for _, q in before do old[q.key] = q end
	for _, q in now do
		local o = old[q.key]
		old[q.key] = nil
		if o and q.objective == o.objective and not q.returnToNpc and (q.progress or 0) > (o.progress or 0) then news = "update" end
	end
	if next(old) then news = "complete" end -- a finished quest leaves the tracker
	return news
end
return Cue
