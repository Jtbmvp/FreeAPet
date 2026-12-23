local SIM=_G.SIM local R=game.ReplicatedStorage.Shared
-- A whole campaign with the real battles, rewards, EXP, income, capture odds, prices and spawn odds. A model of a player, not telemetry:
-- 25 s to find a pet, 8 s per round, one base of ten pets, sells nothing, buys what it needs.
function SIM.campaign(box,seed,o)
 local BM,PM,AM,Cfg=box.req(R.BattleMath),box.req(R.ProgressionMath),box.req(R.AnimalMath),box.Config
 local G=box.req(R.Config.Guardians) local Cap=box.req(game.ServerScriptService.Server.Combat.Capture)
 local QT=box.req(game.ServerScriptService.Server.Phase18.QuestTuning) local cat=box.req(game.ServerScriptService.Server.Phase18.MerchantCatalogues)
 local price={} for _,l in cat.catalogues do for _,p in l do price[p.registryId]=p.price end end
 local rng=Random.new(seed) local roll=function() return rng:NextNumber() end
 local new=box~=SIM.b0 local cm,xm=o.cash or 1,o.xp or 1
 local st={cash=0,t=0,combat=0,passive=0,quest=0,spent=0,fights=0,wins=0,lost=0,caps=3,throws=0,caught=0,rounds=0,ptotal=0}
 local pets={{id=({"Glimmouse","Plazadillo","Spoutle"})[rng:NextInteger(1,3)],level=1,xp=0}}
 local function rate() table.sort(pets,function(a,b) return AM.ValuePerSecond(a.id,1,a.level)>AM.ValuePerSecond(b.id,1,b.level) end) local s=0 local n=0 for i,p in pets do if not p.team and n<10 then n+=1 s+=AM.ValuePerSecond(p.id,1,p.level) end end return s end
 local function power(p) return if new then BM.Power(p.id,p.level) else BM.Stats(p.id,p.level).hp*100 end
 local function team() table.sort(pets,function(a,b) return power(a)>power(b) end) local t={} for i,p in pets do p.team=i<=3 if i<=3 then t[i]=p end end return t end
 local function pass(s) local c=rate()*s*cm st.cash+=c st.passive+=c st.t+=s end
 local function earn(kind,c) c=math.round(c*cm) st.cash+=c st[kind]+=c end
 local function xp(p,a) a*=xm p.xp+=a while p.level<30 and p.xp>=PM.PetXpToNext(p.level,p.id) do p.xp-=PM.PetXpToNext(p.level,p.id) p.level+=1 end end
 local function buy(id,n) local c=(price[id] or 50)*n if st.cash<c then return false end st.cash-=c st.spent+=c return true end
 local function battle(id,level,capture,boss,items)
  local tm=team() local f={} for i,p in tm do f[i]={p.id,p.level} end
  local w,r,A=SIM.fight(box,f,{{id,level}},"smart","ai",roll,{boss=boss,items=items or 0,heal=30})
  st.fights+=1 st.rounds+=r pass(25+8*r)
  if not w then st.lost+=1 return false end
  local got=false
  if capture then for _=1,3 do if st.caps<1 then break end st.caps-=1 st.throws+=1 pass(8) local pet=box.Combat.pet("w",id,level,false) pet.hp=pet.stats.maxHp*.15 if Cap.resolve("Basic",Cap.state(pet,3,false),roll) then got=true break end end end
  local kind=if got then "capture" else "win"
  local best=0 local fought={} for i,p in tm do if A.team[i].hp<A.team[i].stats.maxHp or i==1 or A.active==i then fought[#fought+1]=p best=math.max(best,power(p)) end end
  local rw=BM.Reward and BM.Reward(kind,id,level,if new then best else nil) or {cash=0,petXp=math.floor((10+5*level)*(if got then .5 else 1)),playerXp=(if got then 15+3*level else 20+5*level)}
  for _,p in fought do xp(p,rw.petXp) end earn("combat",rw.cash) st.ptotal+=rw.playerXp st.wins+=1
  if got then st.caught+=1 pets[#pets+1]={id=id,level=level,xp=0} end
  return true,got end
 local quests={Forest={"MissingCatch","SpiritWolfThief"},Desert={"LastDrop","CanteenThief"},Ice={"FrozenTrial","FrozenTrial"},Kingdom={"RoyalRelic","RelicGuardian"}}
 local out={}
 for _,gid in G.order do local g=G.byId[gid] local b=g.biome local list,total={},0 for id,s in Cfg.Species do if s.biome==b and not s.villainOnly and not s.eventOnly then list[#list+1]={id,s.spawnWeight} total+=s.spawnWeight end end table.sort(list,function(x,y) return x[1]<y[1] end)
  local function spawn() local x=roll()*total for _,e in list do x-=e[2] if x<=0 then return e[1] end end return list[1][1] end
  local start=st.t local tries,qdone=0,false local since=0 local first
  while st.t-start<3600*14 do
   local opts={} for i=1,3 do opts[i]=spawn() end table.sort(opts,function(x,y) return Cfg.Rarities[Cfg.Species[x].rarity].order>Cfg.Rarities[Cfg.Species[y].rarity].order end)
   local id=opts[1] local lo,hi=BM.WildLevelRange(id) local L=rng:NextInteger(lo,hi)
   local worst=team()[3] local want=#pets<13 or not worst or (if new then BM.Power(id,L) else BM.Stats(id,L).hp*100)>power(worst)*1.03
   if want and #pets>=40 then want=false end
   if want and st.caps<3 then local n=math.min(5,math.floor(st.cash/price.Basic)) if n>0 and buy("Basic",n) then st.caps+=n end end
   local tm=team() local lvl=0 for _,p in tm do lvl+=p.level end lvl/=#tm
   local it=if st.fights%4==0 and buy("Potion",1) then 1 else 0
   if not battle(id,L,want,nil,it) and L>lvl+4 then pass(20) end since+=1
   local q=quests[b] local enc=QT.encounters[q[2]]
   if not qdone and #tm==3 and lvl>=enc.level-4 and since>=4 then since=0 if battle(enc.speciesId,enc.level,false,nil,0) then qdone=true earn("quest",QT.rewards[q[1]].cash) st.ptotal+=QT.rewards[q[1]].playerXp end end
   if qdone and lvl>=g.boss.level-3 and since>=5 then since=0 tries+=1 local kit=math.min(3,math.floor(st.cash/price.Potion)) buy("Potion",kit)
    local bs=g.boss local won=battle(gid,bs.level,false,function(p) local s=table.clone(p.stats) s.maxHp=math.round(s.maxHp*bs.hp) s.attack=math.round(s.attack*bs.attack) s.defense=math.round(s.defense*bs.defense) p.stats=s end,kit)
    if won then break end end
   if st.fights%25==0 then task.wait() end
  end
  local tm=team() local l,rr=0,"" for _,p in tm do l+=p.level rr..=Cfg.Species[p.id].rarity:sub(1,2) end
  out[#out+1]={biome=b,hours=(st.t-start)/3600,tries=tries,cash=st.cash,level=l/#tm,team=rr,combat=st.combat,passive=st.passive,quest=st.quest,fights=st.fights} end
 st.rate=rate()*3600 st.price=price return st,out end
local function run(box,n,o,name) local S={} local B={} for i=1,n do local s,out=SIM.campaign(box,i*17,o) for k,v in s do if type(v)=="number" then S[k]=(S[k] or 0)+v/n end end for j,b in out do B[j]=B[j] or {} for k,v in b do if type(v)=="number" then B[j][k]=(B[j][k] or 0)+v/n end end B[j].biome=b.biome B[j].team=(B[j].team or "").." "..b.team end end
 local t=("%s: %.1f h, fights %d (%.0f/h), won %.0f%%, rounds %.1f | combat $%d quests $%d passive $%d spent $%d left $%d | base now $%d/h | caught %d of %d throws | player xp %d\n"):format(name,S.t/3600,S.fights,S.fights/S.t*3600,100*S.wins/S.fights,S.rounds/S.fights,S.combat,S.quest,S.passive,S.spent,S.cash,S.rate,S.caught,S.throws,S.ptotal)
 for _,b in B do t..=("   %s %.1f h tries %.1f level %.0f cash %d team%s\n"):format(b.biome,b.hours,b.tries,b.level,b.cash,b.team:sub(1,60)) end return t end
SIM.run=run
local t0=os.clock() local r=run(SIM.new,8,{},"new, free") r..=run(SIM.new,5,{cash=1.1,xp=1.1},"new, VIP") r..=run(SIM.new,5,{cash=2.8,xp=2.7},"new, every boost") return r..(os.clock()-t0)