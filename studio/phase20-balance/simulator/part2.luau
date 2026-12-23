local SIM=_G.SIM
local R=game.ReplicatedStorage.Shared local S=game.ServerScriptService.Server.Combat
local function sub(src,a,b) local i,j=src:find(a,1,true) assert(i,"missing: "..a:sub(1,40)) return src:sub(1,i-1)..b..src:sub(j+1) end
SIM.sub=sub
SIM.src={}
local bm=R.BattleMath.Source
bm=sub(bm,[==[function BattleMath.Stats(speciesId: string, level: number): Stats
	local base = Config.Battle.species[speciesId]]==],[==[-- The balancing tier. "Villain" = a guardian: shown as Mythic, a little stronger (Config.BalanceTuning.pets).
function BattleMath.Rank(speciesId: string): string
	local species = Config.Species[speciesId]
	return if species.villainOnly then "Villain" else species.rarity
end

function BattleMath.Stats(speciesId: string, level: number): Stats
	local base = Config.Battle.species[speciesId]
	local pets = Tuning.pets
	if pets then
		local tier, own = pets.rarity[BattleMath.Rank(speciesId)], pets.species[speciesId]
		local steps, land = level - 1, pets.biome[Config.Species[speciesId].biome or ""] or 1
		return {
			hp = math.round(tier.hp * own[1] * land * (1 + pets.growth.hp * steps)),
			attack = math.round(tier.attack * own[2] * (1 + pets.growth.attack * steps)),
			defense = math.round(tier.defense * own[3] * (1 + pets.growth.defense * steps)),
			speed = base.speed,
		}
	end]==])
bm=sub(bm,"local Config = require(ReplicatedStorage.Shared.Config)","local Config = require(ReplicatedStorage.Shared.Config)\nlocal Tuning = require(ReplicatedStorage.Shared.Config.BalanceTuning)")
SIM.src.BattleMath=bm
local bal=S.Balance.Source
bal=sub(bal,"	local stats = BattleMath.Stats(species, effective)",[==[	local pets = Tuning.pets
	if pets and not pvp then
		local stats = BattleMath.Stats(species, level)
		return { level = level, maxHp = stats.hp, defense = stats.defense, speed = stats.speed, attack = stats.attack,
			pivot = pets.pivot, maxEnergy = 100, resistance = pets.rarity[BattleMath.Rank(species)].resistance }
	end
	local base = Config.Battle.species[species]
	local grown = 1 + Balance.evenGrowth * (effective - 1)
	local stats = { hp = math.floor(base.hp * grown), defense = math.floor(base.defense * grown), speed = math.floor(base.speed * grown) }]==])
bal=sub(bal,"local Balance = {","local Tuning = require(game:GetService(\"ReplicatedStorage\").Shared.Config.BalanceTuning)\nlocal Balance = {\n	evenGrowth = 0.10, -- PvP and co-op bosses: every pet at level 10, on its first statistics (Config.Battle.species)")
bal=bal:gsub("Config%.Progression%.pet%.statGrowth%.%w+","Balance.evenGrowth")
SIM.src.Balance=bal
local reg=R.Combat.Registry.Source
reg=sub(reg,"damage = row.damage, cost = row.cost, crit = row.crit,","damage = row.damage, cost = row.cost, crit = Tuning.critical(Config.Species[species], row),")
reg=sub(reg,"local Config = require(Shared.Config)","local Config = require(Shared.Config)\nlocal Tuning = require(Shared.Config.BalanceTuning)")
SIM.src.Registry=reg
-- tuning text builder
SIM.T={C=0,U=1,R=2,E=3,L=4,M=5,V=5.7,X=6,A=7}
function SIM.tuning(p)
 local names={C="Common",U="Uncommon",R="Rare",E="Epic",L="Legendary",M="Mythic",V="Villain",X="Exotic",A="Ancient"}
 local rows={}
 local function row(k,name) local t=SIM.T[k] rows[#rows+1]=("%s={hp=%f,attack=%f,defense=%f,critical=%f,resistance=%f}"):format(name,p.hp*p.h^(t/7),p.at*p.a^(t/7),p.df*p.d^(t/7),8+2*t,0.02+0.02*t) end
 for k,n in names do row(k,n) end row("A","Exclusive")
 local sp={} for _,l in SIM.byRarity do for _,id in l do local o=(p.own and p.own[id]) or {1,1,1} sp[#sp+1]=("%s={%f,%f,%f}"):format(id,o[1],o[2],o[3]) end end
 local add="\nTuning.pets={pivot=100,growth={hp="..p.gh..",attack="..p.ga..",defense="..(p.gd or 0).."},biome={Forest=1,Desert=1.02,Ice=1.04,Kingdom=1.06},rarity={"..table.concat(rows,",").."},species={"..table.concat(sp,",").."}}\nfunction Tuning.critical(s,row) if row.damage<=0 then return 0 end return math.clamp(math.round(Tuning.pets.rarity[if s.villainOnly then 'Villain' else s.rarity].critical+(row.crit-14)*.6),1,45) end\nreturn Tuning"
 return (R.Config.BalanceTuning.Source:gsub("return Tuning%s*$",function() return add end)) end
function SIM.cand(p) local o=table.clone(SIM.src) o.BalanceTuning=SIM.tuning(p) if p.extra then for k,v in p.extra do o[k]=v end end return SIM.box(o) end
function SIM.group(box,ka,la,kb,lb,n,pol,opt) local w,r,c=0,0,0 for i,a in SIM.byRarity[ka] do for j,b in SIM.byRarity[kb] do if not (ka==kb and i==j) then local x,y=SIM.many(box,{{a,la}},{{b,lb}},n,pol,pol,opt,i*10+j) w+=x r+=y c+=1 end end end return w/c,r/c end
local out={}
for _,p in {{hp=100,h=1.9,at=30,a=1.25,df=25,d=1.6,gh=.012,ga=.0035},{hp=100,h=2.2,at=30,a=1.15,df=25,d=1.6,gh=.010,ga=.003},{hp=100,h=2.6,at=28,a=1.2,df=25,d=1.8,gh=.012,ga=.004},{hp=100,h=1.7,at=30,a=1.15,df=25,d=1.4,gh=.010,ga=.002}} do
 local box=SIM.cand(p) local t=("h%.1f a%.2f gh%.3f ga%.4f | "):format(p.h,p.a,p.gh,p.ga)
 for _,pol in {"smart","ai"} do
  local e=SIM.group(box,"Ancient",10,"Common",10,25,pol) local d=SIM.group(box,"Ancient",1,"Common",30,25,pol)
  local _,r1=SIM.group(box,"Common",3,"Common",3,20,pol) local _,r2=SIM.group(box,"Epic",15,"Epic",15,20,pol) local _,r3=SIM.group(box,"Ancient",28,"Ancient",28,20,pol)
  local ma=SIM.group(box,"Mythic",20,"Exotic",20,15,pol)
  t..=("%s: AvC %.2f A1vC30 %.2f ttk %.1f/%.1f/%.1f MvX %.2f || "):format(pol,e,d,r1,r2,r3,ma) end
 out[#out+1]=t task.wait() end
return table.concat(out,"\n")