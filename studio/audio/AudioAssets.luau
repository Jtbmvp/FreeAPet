--!strict
-- Every sound the system can use, by name. Licensed libraries only: Pro Sound Effects, APM, DistroKid, Roblox.
-- s(id, length, peak, lead, last): MEASURED on a client on 2026-12-22, middle of three plays. peak = loudest
-- PlaybackLoudness; lead = where to start so that the hit lands at once; last = when it stops being audible. Titles: docs/audio/audio-library.csv.
-- id 0 = no asset yet: the entry is a documented placeholder and stays silent.
export type SoundDef = { id: string, seconds: number, peak: number, lead: number, last: number, gain: number }
export type Track = { id: string, volume: number, approved: boolean, fallback: string?, resume: boolean? }

local TARGET = 150 -- the loudness the live click has; gain brings every sound close to it
local function s(id: number, seconds: number, peak: number, lead: number, last: number): SoundDef
	return table.freeze({
		id = if id == 0 then "" else `rbxassetid://{id}`,
		seconds = seconds, peak = peak, lead = math.max(0, lead - 0.02), last = last,
		gain = math.clamp(TARGET / math.max(peak, 1), 0.2, 2.5),
	})
end

local sounds: { [string]: SoundDef } = {
	-- movement
	whooshLight = s(9126229255, 1.02, 451, 0.1, 0.49), whooshAiry = s(9120733724, 1.45, 140, 0.04, 1.07),
	swordWhip = s(9119751604, 1.73, 61, 0.07, 0.85), swordSwish = s(9119749145, 0.96, 328, 0.04, 0.3),
	arrowBy = s(9113158923, 1.12, 127, 0.17, 0.88), leap = s(9120718279, 1.53, 246, 0.42, 1.02),
	wingFlap = s(9120776015, 1.69, 192, 0.22, 1.22), wingFlapSoft = s(9113444620, 2.1, 39, 0.52, 1.81),
	airWhoosh = s(9113077334, 3.33, 114, 0.78, 2.13), reverseWhoosh = s(9120704346, 3.09, 305, 0.17, 2.37),
	-- bodies, claws, shells
	hitBeefy = s(9117969687, 0.62, 468, 0.05, 0.4), hitHeavy = s(9117969717, 0.9, 600, 0.07, 0.6),
	bodyHit = s(9113502506, 1.12, 248, 0.02, 0.5), bodySlap = s(9113511790, 1, 143, 0.02, 0.4),
	punchThud = s(9117972870, 2.34, 154, 0.3, 1.07), headImpact = s(9114788607, 1.15, 161, 0.05, 0.5),
	bite = s(9125466463, 0.51, 371, 0.05, 0.26), biteBone = s(9113539663, 0.81, 54, 0.02, 0.43),
	shellKnock = s(9117973587, 0.77, 153, 0.1, 0.4), knifeSlash = s(9116197504, 0.64, 47, 0.15, 0.51),
	ripPhase = s(9117293487, 2.2, 208, 0.49, 1.28), clothRip = s(9113827071, 0.25, 78, 0.02, 0.19),
	swordIn = s(9119747270, 1.01, 461, 0.17, 0.6),
	-- wood, rock, sand
	woodCrack = s(9120826936, 1.08, 528, 0.07, 0.64), branchSnap = s(9113582284, 1.42, 153, 0.23, 0.47),
	leaves = s(9114576507, 2.2, 71, 0.25, 1.54), leavesRustle = s(9114576220, 2.28, 300, 0.28, 0.83),
	leavesSlide = s(9116258312, 5.85, 247, 1.05, 5.31),
	rockImpact = s(9118612665, 2.14, 566, 0.1, 0.94), rockLarge = s(9118617342, 0.86, 826, 0.05, 0.3),
	rockSmash = s(9125869505, 1.58, 203, 0.02, 0.53), rockDebris = s(9118582938, 2.32, 87, 0.2, 0.8),
	quakeDebris = s(9114221862, 5.35, 135, 0.1, 2.45), avalanche = s(9113220110, 2.83, 155, 0.13, 2.37),
	stoneMove = s(9118647359, 1.05, 179, 0.64, 0.92), stoneSlab = s(9113807062, 4.71, 232, 0.45, 2.2),
	boomDeep = s(9125404320, 2.96, 279, 0.07, 1.69), boomReverb = s(9125484526, 5.41, 483, 0.05, 1.41),
	giantStep = s(9125404769, 3.45, 325, 0.02, 1.6), whomp = s(9119855716, 2.93, 202, 0.34, 1.81),
	sandSilt = s(9118770616, 1.97, 161, 0.19, 1.3), sandSlide = s(9118771226, 1.21, 29, 0.05, 0.53),
	-- elements
	fireWhoosh = s(9114446852, 0.83, 116, 0.12, 0.38), fireWhoosh2 = s(9114446277, 1.5, 227, 0.25, 0.8),
	fireBurst = s(9117985933, 1.93, 297, 0.3, 0.94), fireBurst2 = s(9117983605, 1.48, 439, 0.4, 0.9),
	flameLicks = s(9114463219, 1.69, 175, 0.32, 0.94), explosionSmall = s(9119236749, 2.25, 126, 0.05, 0.8),
	iceCrack = s(9114858583, 4.05, 388, 0.2, 1.6), iceCrack2 = s(9114858588, 3.7, 393, 0.4, 1.5),
	iceShatter = s(9114855870, 2.1, 252, 0.2, 0.8), iceShatter2 = s(9114856215, 1.99, 371, 0.35, 0.9),
	iceBreak = s(9125610574, 3.02, 502, 0.57, 1.41), iceFreeze = s(9125611419, 2.47, 573, 0.4, 1.8),
	snowDig = s(9126274119, 0.77, 16, 0.12, 0.5),
	splashSmall = s(9125702803, 0.78, 50, 0.02, 0.53), splashMid = s(9117822127, 3.27, 98, 0.15, 1.8),
	splashBig = s(9120585252, 3.61, 192, 0.17, 1.92), splashDeep = s(9119476512, 3.62, 181, 0.24, 1.41),
	splashFountain = s(9119293555, 2.79, 40, 0.05, 1.02), bubbles = s(9120310416, 0.57, 181, 0.1, 0.4),
	waterFast = s(9118859146, 2.17, 238, 0.23, 1.64), waveSpray = s(9120618797, 4.5, 138, 0.77, 2.4),
	windBoom = s(9120769331, 5.83, 783, 0.3, 1.2),
	zap = s(9114277757, 0.97, 82, 0.02, 0.68), zap2 = s(9114277402, 2.08, 163, 0.15, 0.7),
	lightningFlash = s(9116274415, 2.55, 155, 0.13, 1.4), thunderCrack = s(9126068434, 4.59, 161, 0.23, 2.75),
	static = s(9114246318, 3.02, 103, 0.74, 1.7),
	-- magic, shadow, light
	magicWhoosh = s(9125646918, 1.82, 28, 1.07, 1.47), magicWhoosh2 = s(9125647212, 2.94, 42, 1.17, 2.2),
	magicGrowl = s(9125646252, 1.57, 75, 0.15, 0.8), magicToneFall = s(9116418035, 3.29, 83, 0.75, 2.4),
	magicShimmer = s(9116420641, 4.92, 159, 1.28, 3.09), magicChime = s(9116395089, 2.46, 19, 0.02, 1.71),
	magicTwirl = s(9125644321, 2.28, 107, 0.17, 1.22), magicPoof = s(9116405618, 1.12, 210, 0.07, 0.5),
	magicSwirl = s(9116408442, 4.23, 95, 1.08, 2.8), magicStinger = s(9125641284, 5.14, 78, 0.35, 1.6),
	magicRing = s(9125643855, 3.25, 253, 1.15, 2.4), magicZoom = s(9125648149, 0.72, 176, 0.1, 0.49),
	sparkle = s(9119447936, 5.28, 40, 0.47, 2.22), sparkle2 = s(9119448154, 5, 76, 1.99, 3.2),
	darkSting = s(9126005984, 3.43, 128, 0.48, 1.49), ghostExhale = s(9114572768, 2.67, 20, 0.22, 1.6),
	timeWarp = s(9126102564, 5.81, 63, 0.02, 2.2), reverseHit = s(9119707271, 1, 159, 0.1, 0.5),
	energyGrowl = s(9114315051, 2.38, 324, 0.23, 0.9), powerSweet = s(9117886786, 1.94, 221, 0.04, 0.85),
	powerRise = s(9119816710, 2.92, 128, 0.37, 1.75), powerPhase = s(9117297453, 3.16, 156, 0.95, 2),
	powerDown = s(9117870863, 1.02, 94, 0.02, 0.7),
	-- metal
	shieldClang = s(9119072660, 0.74, 699, 0.02, 0.5), shieldClang2 = s(9119072674, 1.26, 427, 0.02, 0.6),
	metalRing = s(9114776385, 4.82, 224, 0.5, 2), anvil = s(9125362690, 1.09, 135, 0.02, 0.5),
	ting = s(9125594243, 1.39, 195, 0.02, 0.6), bellToll = s(9113803218, 3.64, 75, 0.02, 2.2),
	-- creatures
	wolfHowl = s(9120790529, 3.51, 448, 0.3, 2.45), wolfGrowl = s(9120788137, 2.34, 208, 0.69, 1.2),
	lionRoar = s(9125629454, 3.6, 318, 0.45, 1.5), lionSnarl = s(9116303194, 2.59, 241, 0.32, 1.1),
	tigerRoar = s(9120048719, 2.12, 666, 0.27, 0.9), creatureRoar2 = s(9113980319, 3.12, 108, 0.2, 1.56),
	spiderHiss = s(9113991080, 1.51, 117, 0.02, 0.9), snakeHiss = s(9119303861, 0.7, 123, 0.02, 0.41),
	raven = s(9118066673, 1.22, 111, 0.19, 0.45), ravenShort = s(9118066003, 0.88, 112, 0.07, 0.36),
	hawk = s(9125598512, 2.4, 93, 0.29, 1.28), snore = s(9114663393, 4.92, 63, 0.42, 2.2),
	squish = s(9119560180, 2.21, 77, 0.07, 0.9), slime = s(9119990452, 1.25, 127, 0.12, 0.41),
	-- screens, shop, capsules
	uiTick = s(10066931761, 0.2, 30, 0.02, 0.18), switch = s(9119717523, 0.23, 157, 0.02, 0.2),
	switchSoft = s(9119717529, 0.23, 157, 0.02, 0.2), page = s(9118835414, 1.49, 78, 0.35, 0.96),
	coins = s(9113849492, 1.24, 65, 0.02, 0.6), cashRegister = s(9113728042, 2.11, 338, 1.28, 1.75),
	pop = s(9117847793, 0.81, 158, 0.17, 0.4), suction = s(9119669074, 0.91, 514, 0.34, 0.6),
	stingBright = s(1840076509, 2.25, 378, 0.02, 2.2), stingWin = s(1839881844, 5.42, 449, 0.05, 4.6),
	stingLevel = s(9044739323, 4.7, 160, 0.07, 4.1),
	-- Christmas event (prepared, not approved)
	chains = s(9113764330, 2.31, 620, 0.12, 0.9), chainRattle = s(9113763590, 0.87, 217, 0.28, 0.64),
	sleighBells = s(9114826043, 5.28, 83, 1.22, 3.22), evilLaugh = s(9116239130, 4.48, 100, 0.57, 2.3),
	whipCrack = s(9126211237, 1.65, 201, 0.15, 0.58),
	-- loops
	windLoop = s(9114625745, 65.99, 121, 0, 65.99), birdsLoop = s(9112831284, 36.01, 33, 0, 36.01),
}

-- Music. The first seven are the live IslandMusic tracks and volumes, unchanged. approved = the developer uses it today.
local function track(id: number, volume: number, approved: boolean, extra: any?): Track
	local t: any = { id = if id == 0 then "" else `rbxassetid://{id}`, volume = volume, approved = approved }
	for k, v in extra or {} do t[k] = v end
	return table.freeze(t)
end
local tracks: { [string]: Track } = {
	lobby = track(70622209519675, 0.45, true, { resume = true }), -- Christmas song: needs a replacement after the season
	forest = track(9043255712, 0.5, true, { resume = true }),
	desert = track(138183693923881, 0.4, true, { resume = true }),
	ice = track(9042151938, 0.38, true, { resume = true }),
	kingdom = track(122110178752633, 0.45, true, { resume = true }),
	castle = track(114382294617189, 0.4, true, { resume = true }),
	battle = track(108206225232861, 0.5, true),
	boss = track(0, 0.5, false, { fallback = "battle" }), -- placeholder: no villain battle theme chosen
	pvp = track(0, 0.5, false, { fallback = "battle" }), -- placeholder: 1v1 uses the battle theme today
	krampusPrelude = track(123829654502123, 0.45, false), -- Carol of the Bells (Dark Piano Version), Myuu: proposal
	krampusBattle = track(1837301451, 0.4, false, { fallback = "battle" }), -- Epic Battle Simulator, APM: proposal
}
return table.freeze({ sounds = table.freeze(sounds), tracks = table.freeze(tracks), TARGET = TARGET })
