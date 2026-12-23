local SIM=_G.SIM local o={} local S=game.ServerScriptService.Server.Combat
local function krampus(box,players,n,seed)
 local E=box.req(S.BossEncounter) local def=box.req(game.ReplicatedStorage.Shared.Combat.Bosses).Krampus
 local rng=Random.new(seed) local roll=function() return rng:NextNumber() end local w,t=0,0
 for i=1,n do local s=E.new(def,"x",0)
  for u=1,players do local pets={} for k=1,3 do local id repeat id=SIM.ids[rng:NextInteger(1,#SIM.ids)] until id~="Krampus" pets[k]={id=u.."."..k,speciesId=id,level=20} end
   assert(E.join(s,u,"p"..u,pets,{items={}})) E.ready(s,u) end
  local now=0 E.transition(s,now,roll) for _,m in s.order do E.vote(s,m.user,"Intro") end E.transition(s,now,roll)
  while not s.result do now+=10 for _,m in s.order do local p=box.Combat.prompt(m.actor) if p=="act" or p=="switch" then local a=SIM.smart(box,m.actor,s.boss,roll) a.turn=s.turn E.submit(s,m.user,a) end end if not E.round(s,now) then now+=60 E.round(s,now) end end
  if s.result=="Victory" then w+=1 end t+=s.turn if i%25==0 then task.wait() end end
 return w/n,t/n end
SIM.krampus=krampus
for _,k in {{"before",SIM.b0},{"now",SIM.new}} do local t=k[1] for p=1,4 do local w,r=krampus(k[2],p,350,7) t..=(" %dp %.2f/%.1f"):format(p,w,r) end o[#o+1]=t task.wait() end
-- guardians: teams a player has at that point of the road
local G=SIM.new.req(game.ReplicatedStorage.Shared.Config.Guardians)
local teams={Carnivex={{"Uncommon","Uncommon","Rare"},10,{"Uncommon","Rare","Epic"},12},Pharaodile={{"Uncommon","Rare","Rare"},16,{"Rare","Epic","Epic"},18},SnowGolem={{"Rare","Rare","Epic"},21,{"Rare","Epic","Legendary"},23},CursedJester={{"Rare","Epic","Epic"},26,{"Epic","Legendary","Mythic"},28}}
SIM.gteams=teams
function SIM.guardian(box,id,hp,at,df,kinds,lvl,n,opt) local L=G.byId[id].boss.level local rng=Random.new(11) local roll=function() return rng:NextNumber() end local w,r=0,0
 for i=1,n do local team={} for k,kk in kinds do local l=SIM.byRarity[kk] team[k]={l[rng:NextInteger(1,#l)],lvl} end
  local a,t=SIM.fight(box,team,{{id,L}},"smart","ai",roll,{items=opt,heal=30,boss=function(p) local s=table.clone(p.stats) s.maxHp=math.round(s.maxHp*hp) s.attack=math.round(s.attack*at) s.defense=math.round(s.defense*df) p.stats=s end}) if a then w+=1 end r+=t if i%50==0 then task.wait() end end return w/n,r/n end
for _,id in G.order do local g=G.byId[id].boss local t=id local tm=teams[id] for _,m in {{1.4,1},{1.6,1.15},{1.8,1.3},{2,1.45}} do local a,r=SIM.guardian(SIM.new,id,m[1],m[2],1,tm[1],tm[2],250,2) local b=SIM.guardian(SIM.new,id,m[1],m[2],1,tm[3],tm[4],250,4) t..=(" | x%.1f/%.2f %.2f %.2f r%.0f"):format(m[1],m[2],a,b,r) end
 local a,r=SIM.guardian(SIM.b0,id,g.hp,1,1,tm[1],tm[2],250,2) o[#o+1]=t..(" | BEFORE %.2f r%.0f"):format(a,r) end
return table.concat(o,"\n")