--!strict
-- One entry for each of the 140 abilities, written individually. Presentation only.
-- "profile | preparation | movement | impact | magic | tail | speed"   ("-" = no layer)
-- Preparation and movement play when the attack begins (Anticipation); impact, magic and tail on its hit frame.
-- "Configured" is not "approved": all sounds load, but nobody has listened to these mixes yet.
export type Entry = { profile: string, speed: number, preparation: string?, movement: string?, impact: string?, magic: string?, tail: string? }
local Audio = {}
Audio.PROFILES = table.freeze({ "physical", "claw", "ground", "magic", "fire", "ice", "water", "nature", "wind", "lightning", "shadow", "divine", "healing", "buff", "utility" })
Audio.LAYERS = table.freeze({ "preparation", "movement", "impact", "magic", "tail" })
Audio.VOLUME = table.freeze({ preparation = 0.4, movement = 0.45, impact = 0.8, magic = 0.55, tail = 0.35 })
Audio.DELAY = table.freeze({ preparation = 0, movement = 0.12, impact = 0, magic = 0.03, tail = 0.16 })

local rows: { [string]: string } = {
	["Glimmouse.SparkPounce"] = "lightning | - | leap | bodyHit | zap | - | 1.2",
	["Glimmouse.StaticTail"] = "lightning | static | swordWhip | bodySlap | zap2 | - | 1.1",
	["Glimmouse.GlimmerPulse"] = "lightning | powerRise | magicZoom | lightningFlash | magicRing | sparkle | 1.1",
	["Glimmouse.HyperCharge"] = "buff | static | - | powerPhase | lightningFlash | sparkle | 1.15",
	["Plazadillo.ShellBash"] = "physical | - | airWhoosh | shellKnock | punchThud | rockDebris | 0.95",
	["Plazadillo.MoltenSweep"] = "fire | fireWhoosh | swordWhip | hitHeavy | flameLicks | - | 0.9",
	["Plazadillo.MagmaStomp"] = "fire | energyGrowl | - | giantStep | fireBurst | quakeDebris | 0.9",
	["Plazadillo.IronShell"] = "buff | - | - | metalRing | shieldClang2 | - | 0.85",
	["Spoutle.AquaBite"] = "water | - | waterFast | bite | splashSmall | bubbles | 1",
	["Spoutle.SplashPounce"] = "water | bubbles | leap | bodyHit | splashMid | - | 1.05",
	["Spoutle.TidalBurst"] = "water | waveSpray | - | splashDeep | splashBig | - | 1",
	["Spoutle.Refresh"] = "healing | bubbles | - | magicChime | splashFountain | sparkle | 1.1",
	["AcornSquirrel.AcornToss"] = "nature | leavesRustle | arrowBy | shellKnock | - | - | 1.25",
	["AcornSquirrel.NimbleLeap"] = "physical | leavesRustle | leap | bodySlap | - | - | 1.2",
	["AcornSquirrel.TailFlick"] = "physical | - | swordWhip | bodySlap | leaves | - | 1.3",
	["AcornSquirrel.ForestFocus"] = "buff | leaves | - | powerSweet | magicTwirl | - | 1.1",
	["HoppingMushroom.SporePuff"] = "nature | - | - | magicPoof | squish | - | 1.1",
	["HoppingMushroom.MushroomBounce"] = "nature | - | leap | punchThud | squish | - | 1.15",
	["HoppingMushroom.ToxicCloud"] = "nature | slime | - | magicPoof | spiderHiss | bubbles | 0.85",
	["HoppingMushroom.Regrowth"] = "healing | leavesRustle | - | magicTwirl | leaves | sparkle | 1",
	["BranchDeer.BranchCharge"] = "nature | leavesRustle | airWhoosh | woodCrack | - | branchSnap | 1",
	["BranchDeer.HoofSlam"] = "ground | - | - | rockLarge | boomDeep | rockDebris | 1.05",
	["BranchDeer.ThornBurst"] = "nature | branchSnap | arrowBy | clothRip | woodCrack | - | 1.1",
	["BranchDeer.NaturesGuard"] = "buff | leavesSlide | - | stoneMove | magicSwirl | - | 1",
	["EmeraldMantis.EmeraldSlice"] = "claw | - | swordWhip | knifeSlash | ting | - | 1.1",
	["EmeraldMantis.DoubleSlash"] = "claw | swordIn | swordSwish | ripPhase | knifeSlash | - | 1.1",
	["EmeraldMantis.VenomClaw"] = "claw | spiderHiss | swordWhip | clothRip | squish | - | 1",
	["EmeraldMantis.HuntingFocus"] = "buff | spiderHiss | - | powerRise | ting | - | 1.1",
	["SpiritWolf.SpiritFang"] = "magic | wolfGrowl | - | bite | magicWhoosh | - | 1",
	["SpiritWolf.PhantomLeap"] = "shadow | ghostExhale | leap | bodyHit | reverseHit | - | 1",
	["SpiritWolf.LunarHowl"] = "magic | - | - | wolfHowl | magicSwirl | - | 1",
	["SpiritWolf.EtherealGuard"] = "buff | ghostExhale | - | magicRing | sparkle2 | - | 0.95",
	["MoonKitsune.LunarSpark"] = "magic | magicTwirl | magicZoom | zap | magicRing | - | 1.1",
	["MoonKitsune.MysticSweep"] = "magic | magicChime | magicWhoosh2 | bodySlap | magicStinger | - | 1.05",
	["MoonKitsune.Moonfire"] = "fire | magicTwirl | fireWhoosh | fireBurst2 | magicShimmer | flameLicks | 1.05",
	["MoonKitsune.Illusion"] = "utility | reverseWhoosh | - | magicToneFall | magicPoof | - | 1",
	["TwilightGolem.StoneFist"] = "ground | stoneMove | airWhoosh | rockImpact | - | - | 1",
	["TwilightGolem.Earthquake"] = "ground | energyGrowl | - | boomReverb | quakeDebris | avalanche | 0.95",
	["TwilightGolem.TwilightCrush"] = "ground | stoneSlab | - | rockLarge | darkSting | quakeDebris | 0.85",
	["TwilightGolem.StoneFortress"] = "buff | stoneMove | - | stoneSlab | powerSweet | - | 0.9",
	["ElderTreeSeraph.RootGrasp"] = "nature | leavesSlide | - | woodCrack | squish | - | 0.85",
	["ElderTreeSeraph.AncientBloom"] = "nature | magicTwirl | - | magicStinger | leaves | sparkle | 0.95",
	["ElderTreeSeraph.VerdantWrath"] = "nature | woodCrack | airWhoosh | boomDeep | branchSnap | leavesSlide | 0.9",
	["ElderTreeSeraph.EternalGrowth"] = "healing | leaves | - | bellToll | magicSwirl | sparkle2 | 0.9",
	["RunningCactus.NeedleBurst"] = "nature | - | arrowBy | clothRip | - | sandSlide | 1.3",
	["RunningCactus.CactusKick"] = "physical | sandSlide | leap | hitBeefy | - | - | 1.1",
	["RunningCactus.PricklySpin"] = "nature | sandSilt | swordWhip | ripPhase | branchSnap | - | 1.1",
	["RunningCactus.ThornArmor"] = "buff | branchSnap | - | woodCrack | powerSweet | - | 0.95",
	["BallScorpion.PincerSnap"] = "claw | - | swordSwish | biteBone | shellKnock | - | 1.15",
	["BallScorpion.VenomSting"] = "claw | snakeHiss | arrowBy | clothRip | squish | - | 1.15",
	["BallScorpion.RollingStrike"] = "ground | sandSlide | airWhoosh | hitHeavy | rockDebris | sandSilt | 1",
	["BallScorpion.SandGuard"] = "buff | sandSilt | - | stoneMove | sandSlide | - | 0.9",
	["SunCamel.SolarKick"] = "fire | sandSlide | leap | hitBeefy | fireWhoosh2 | - | 0.95",
	["SunCamel.SandBreath"] = "wind | - | airWhoosh | sandSilt | snakeHiss | sandSlide | 0.9",
	["SunCamel.DesertStomp"] = "ground | sandSlide | - | giantStep | rockImpact | sandSilt | 1",
	["SunCamel.SunRecovery"] = "healing | magicSwirl | - | magicChime | powerRise | sparkle | 0.95",
	["EmberLizard.EmberBite"] = "fire | flameLicks | - | bite | fireWhoosh | - | 1.1",
	["EmberLizard.FlameTail"] = "fire | - | swordWhip | bodySlap | fireWhoosh2 | flameLicks | 1",
	["EmberLizard.ScorchBreath"] = "fire | spiderHiss | fireWhoosh2 | fireBurst | explosionSmall | flameLicks | 1",
	["EmberLizard.HeatCharge"] = "buff | flameLicks | - | powerRise | fireWhoosh | - | 1",
	["SandWyrm.SandSnap"] = "claw | sandSlide | - | bite | rockDebris | sandSilt | 0.9",
	["SandWyrm.DuneCoil"] = "ground | sandSilt | stoneMove | hitHeavy | quakeDebris | - | 0.9",
	["SandWyrm.Sandstorm"] = "wind | - | airWhoosh | windBoom | sandSilt | sandSlide | 0.9",
	["SandWyrm.DesertAmbush"] = "ground | creatureRoar2 | - | rockSmash | boomReverb | sandSilt | 0.9",
	["EclipseSphinx.EclipseClaw"] = "claw | lionSnarl | swordWhip | ripPhase | reverseHit | - | 0.95",
	["EclipseSphinx.SolarBeam"] = "divine | powerRise | magicZoom | fireBurst2 | magicRing | flameLicks | 0.95",
	["EclipseSphinx.LunarRoar"] = "magic | - | - | lionRoar | magicSwirl | - | 0.95",
	["EclipseSphinx.RoyalGuard"] = "buff | stoneSlab | - | shieldClang | bellToll | - | 0.9",
	["MirageDjinn.MirageBolt"] = "magic | magicChime | magicZoom | zap2 | magicPoof | - | 1",
	["MirageDjinn.PhantomWave"] = "shadow | reverseWhoosh | magicWhoosh2 | whomp | ghostExhale | - | 1",
	["MirageDjinn.DesertCurse"] = "shadow | snakeHiss | - | darkSting | sandSilt | - | 0.9",
	["MirageDjinn.MysticVeil"] = "buff | magicWhoosh | - | magicShimmer | sandSlide | - | 0.95",
	["AnubisSovereign.SovereignStrike"] = "divine | swordIn | airWhoosh | anvil | metalRing | - | 0.9",
	["AnubisSovereign.SoulPulse"] = "shadow | ghostExhale | - | whomp | magicStinger | - | 0.9",
	["AnubisSovereign.EternalJudgment"] = "divine | powerRise | - | boomReverb | bellToll | thunderCrack | 0.9",
	["AnubisSovereign.PharaohsBlessing"] = "buff | sparkle | - | bellToll | powerPhase | sparkle2 | 0.95",
	["Tusklet.TuskJab"] = "physical | - | swordWhip | hitBeefy | - | - | 1.15",
	["Tusklet.SnowTackle"] = "ice | snowDig | leap | bodyHit | iceBreak | - | 1.1",
	["Tusklet.FrostStomp"] = "ice | - | - | punchThud | iceCrack2 | - | 1.1",
	["Tusklet.ThickFur"] = "buff | snowDig | - | bodySlap | powerSweet | - | 0.9",
	["SnowHorn.IceHorn"] = "ice | - | airWhoosh | headImpact | iceShatter | - | 1",
	["SnowHorn.FrozenCharge"] = "ice | snowDig | airWhoosh | hitHeavy | iceShatter2 | iceBreak | 0.95",
	["SnowHorn.SnowCrash"] = "ice | snowDig | - | boomDeep | iceFreeze | avalanche | 1",
	["SnowHorn.WinterGuard"] = "buff | iceFreeze | - | stoneMove | magicRing | - | 1",
	["FrostClaw.FrostPinch"] = "ice | - | swordSwish | biteBone | iceCrack | - | 1.15",
	["FrostClaw.CrystalSlash"] = "ice | ting | swordWhip | knifeSlash | iceShatter | - | 1.1",
	["FrostClaw.GlacialSnap"] = "ice | iceCrack2 | - | shellKnock | iceFreeze | - | 1",
	["FrostClaw.IceArmor"] = "buff | iceFreeze | - | iceCrack | shieldClang2 | - | 1",
	["SilverwardBear.PolarSwipe"] = "claw | - | airWhoosh | clothRip | hitBeefy | - | 0.85",
	["SilverwardBear.SilverSlam"] = "ground | lionSnarl | - | rockSmash | boomDeep | metalRing | 0.85",
	["SilverwardBear.ArcticRoar"] = "ice | - | - | tigerRoar | windBoom | - | 0.75",
	["SilverwardBear.Hibernation"] = "healing | snore | - | magicSwirl | magicChime | sparkle | 0.85",
	["SaberTooth.SaberFang"] = "claw | tigerRoar | - | bite | knifeSlash | - | 1",
	["SaberTooth.PredatorLeap"] = "physical | lionSnarl | leap | bodyHit | ripPhase | - | 0.95",
	["SaberTooth.FrozenRend"] = "ice | - | swordWhip | ripPhase | iceShatter2 | - | 0.95",
	["SaberTooth.HuntersInstinct"] = "buff | lionSnarl | - | tigerRoar | powerSweet | - | 0.95",
	["Valkyra.FrozenFeather"] = "ice | wingFlapSoft | arrowBy | ting | iceShatter | - | 1.15",
	["Valkyra.ArcticGust"] = "wind | wingFlap | airWhoosh | windBoom | iceBreak | - | 1.1",
	["Valkyra.CrystalDive"] = "ice | hawk | leap | rockImpact | iceShatter2 | sparkle | 1.05",
	["Valkyra.AuroraBlessing"] = "healing | wingFlapSoft | - | magicShimmer | sparkle2 | - | 1.1",
	["Behemoth.TitanStomp"] = "ground | - | - | giantStep | boomReverb | - | 0.8",
	["Behemoth.GlacierCrush"] = "ice | iceCrack | - | rockLarge | iceBreak | quakeDebris | 0.8",
	["Behemoth.Avalanche"] = "ice | energyGrowl | - | boomReverb | iceFreeze | avalanche | 0.8",
	["Behemoth.MountainGuard"] = "buff | stoneMove | - | stoneSlab | rockImpact | - | 0.8",
	["Oblivion.VoidPulse"] = "shadow | reverseHit | - | whomp | timeWarp | - | 0.95",
	["Oblivion.FrozenEclipse"] = "ice | reverseWhoosh | - | iceShatter | darkSting | - | 0.85",
	["Oblivion.AbyssalWave"] = "shadow | darkSting | magicGrowl | boomDeep | timeWarp | ghostExhale | 0.85",
	["Oblivion.AbsoluteZero"] = "ice | iceFreeze | - | iceCrack | powerDown | iceBreak | 0.85",
	["CobbleRat.CobbleBite"] = "physical | - | - | bite | rockDebris | - | 1.25",
	["CobbleRat.RuinDash"] = "physical | stoneMove | leap | bodyHit | rockSmash | - | 1.2",
	["CobbleRat.DustFlick"] = "ground | - | swordWhip | sandSlide | magicPoof | - | 1.25",
	["CobbleRat.ScavengerFocus"] = "buff | biteBone | - | powerSweet | coins | - | 1.2",
	["NightCrow.ShadowPeck"] = "shadow | raven | - | biteBone | reverseHit | - | 1.2",
	["NightCrow.RavenGust"] = "wind | wingFlap | airWhoosh | whomp | raven | - | 1.1",
	["NightCrow.DarkFeather"] = "shadow | wingFlapSoft | arrowBy | knifeSlash | darkSting | - | 1.1",
	["NightCrow.NightWatch"] = "buff | ravenShort | - | powerPhase | ghostExhale | - | 1",
	["AshenHound.AshenBite"] = "fire | wolfGrowl | - | bite | fireWhoosh2 | - | 0.95",
	["AshenHound.CinderPounce"] = "fire | wolfGrowl | leap | bodyHit | fireBurst2 | flameLicks | 1",
	["AshenHound.HollowHowl"] = "shadow | - | - | wolfHowl | reverseWhoosh | - | 0.8",
	["AshenHound.EmberGuard"] = "buff | flameLicks | - | stoneMove | fireWhoosh2 | - | 0.95",
	["DreadOwl.SilentStrike"] = "claw | wingFlapSoft | swordSwish | clothRip | reverseHit | - | 1",
	["DreadOwl.DreadGust"] = "wind | wingFlap | airWhoosh | windBoom | ghostExhale | - | 0.95",
	["DreadOwl.MidnightGlare"] = "shadow | - | - | darkSting | magicSwirl | - | 0.95",
	["DreadOwl.SilentFocus"] = "buff | ghostExhale | - | powerRise | whomp | - | 0.9",
	["PhantomSteed.PhantomKick"] = "physical | ghostExhale | leap | hitBeefy | reverseHit | - | 0.9",
	["PhantomSteed.SpectralCharge"] = "shadow | reverseWhoosh | airWhoosh | hitHeavy | magicWhoosh2 | ghostExhale | 0.95",
	["PhantomSteed.HollowStomp"] = "ground | - | - | giantStep | darkSting | - | 0.9",
	["PhantomSteed.GhostlyResolve"] = "buff | ghostExhale | - | powerPhase | magicRing | - | 0.85",
	["Vespernox.DuskStrike"] = "shadow | - | swordWhip | ripPhase | magicGrowl | - | 0.9",
	["Vespernox.ShadowPulse"] = "shadow | energyGrowl | - | whomp | reverseWhoosh | - | 0.9",
	["Vespernox.Nightfall"] = "shadow | bellToll | - | boomReverb | timeWarp | ghostExhale | 0.9",
	["Vespernox.DarkRenewal"] = "healing | reverseWhoosh | - | magicSwirl | whomp | sparkle | 0.85",
	["RuinedDragon.RuinClaw"] = "claw | creatureRoar2 | swordWhip | ripPhase | rockDebris | - | 0.8",
	["RuinedDragon.AncientBreath"] = "fire | energyGrowl | - | fireBurst | fireWhoosh2 | explosionSmall | 0.8",
	["RuinedDragon.DragonSweep"] = "physical | wingFlap | airWhoosh | hitHeavy | rockSmash | - | 0.8",
	["RuinedDragon.RuinedScales"] = "buff | stoneMove | - | shieldClang2 | stoneSlab | - | 0.8",
	["FallenGargoyle.GraniteStrike"] = "ground | stoneMove | airWhoosh | rockSmash | headImpact | - | 0.9",
	["FallenGargoyle.WingCrush"] = "ground | wingFlap | - | rockImpact | hitHeavy | - | 0.85",
	["FallenGargoyle.CathedralSlam"] = "ground | bellToll | - | boomReverb | rockLarge | quakeDebris | 0.8",
	["FallenGargoyle.Petrification"] = "buff | stoneMove | - | rockDebris | stoneSlab | powerDown | 0.85",
}

local entries: { [string]: Entry } = {}
for id, text in rows do
	local p = string.split(text, " | ")
	assert(#p == 7, id)
	local entry: any = { profile = p[1], speed = assert(tonumber(p[7]), id) }
	for i, name in Audio.LAYERS do entry[name] = if p[i + 1] ~= "-" then p[i + 1] else nil end
	entries[id] = table.freeze(entry)
end
Audio.entries = table.freeze(entries)

-- The layers for one part of the attack: "begin" or "hit". strength (0..1) follows the ability's damage.
function Audio.layers(id: string, part: string, strength: number?): { any }?
	local entry = entries[id]
	if not entry then return nil end
	local out, scale = {}, 0.85 + 0.3 * math.clamp(strength or 0, 0, 1)
	for _, name in if part == "begin" then { "preparation", "movement" } else { "impact", "magic", "tail" } do
		local sound = (entry :: any)[name]
		if sound then
			table.insert(out, { sound = sound, volume = Audio.VOLUME[name] * scale, speed = entry.speed, at = Audio.DELAY[name] })
		end
	end
	return out
end

-- Every sound a pet can make, to load them before its first attack.
function Audio.soundsOf(species: string): { string }
	local seen: { [string]: boolean }, out: { string } = {}, {}
	for id, entry in entries do
		if string.sub(id, 1, #species + 1) == species .. "." then
			for _, name in Audio.LAYERS do
				local sound = (entry :: any)[name]
				if sound and not seen[sound] then
					seen[sound] = true
					table.insert(out, sound)
				end
			end
		end
	end
	return out
end

return table.freeze(Audio)
