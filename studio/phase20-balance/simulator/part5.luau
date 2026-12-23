local SIM=_G.SIM
local T={Common=0,Uncommon=1,Rare=2.05,Epic=3.1,Legendary=4.2,Mythic=5.3,Villain=6.2,Exotic=6.6,Ancient=8,Exclusive=8}
local off={Desert=.1,Ice=.2,Kingdom=.3}
for id,s in SIM.b0.Config.Species do SIM.tier[id]=T[if s.villainOnly then "Villain" else s.rarity]+(s.biome and off[s.biome] or 0) end
SIM.rows.Ancient={172,24.5} SIM.rows.Exclusive={172,24.5}
-- same fit, three smart fights to one ordinary-AI fight
function SIM.fit2(p,step,seconds,level)
 p.own=p.own or {} for id,a in SIM.arch do p.own[id]=p.own[id] and {p.own[id][1],a[1],a[2]} or {1,a[1],a[2]} end
 local box=SIM.cand(p) local sp=box.req(game.ReplicatedStorage.Shared.Config.BalanceTuning).pets.species
 local rng=Random.new(9) local roll=function() return rng:NextNumber() end
 local t0,it,n=os.clock(),0,#SIM.ids
 while os.clock()-t0<seconds do it+=1
  local g={} for _,id in SIM.ids do g[id]=0 end
  local pol=if it%4==0 then "ai" else "smart"
  for i=1,n do for j=i+1,n do local a,b=SIM.ids[i],SIM.ids[j]
    local w=SIM.fight(box,{{a,level}},{{b,level}},pol,pol,roll)
    local d=1/(1+math.exp(-step*(SIM.tier[a]-SIM.tier[b])))-(if w then 1 else 0) g[a]+=d g[b]-=d end end
  local lr=.9/n*math.max(.12,1/(1+it/14))
  for id,d in g do sp[id][1]=math.clamp(sp[id][1]*math.exp(d*lr),.4,2.6) end
  task.wait() end
 for id,v in sp do p.own[id]={math.round(v[1]*100)/100,v[2],v[3]} end
 return SIM.cand(p),it end
local p={gh=.0115,ga=.001} local box,it=SIM.fit2(p,.44,75,15) SIM.P=p SIM.box1=box
local o={"it "..it,SIM.report(box)}
local names={"Common","Uncommon","Rare","Epic","Legendary","Mythic","Villain","Exotic","Ancient"}
for _,L in {15} do for i,a in names do local t=("%-10s"):format(a) for j,b in names do local w,r=SIM.group(box,a,L,b,L,24,"smart") t..=(" %3.0f/%4.1f"):format(w*100,r) end o[#o+1]=t task.wait() end end
for n,l in SIM.byRarity do local t=n..": " for _,id in l do local s=box.Balance.stats(id,1,false) local z=box.Balance.stats(id,30,false) t..=("%s %d/%d/%d>%d/%d "):format(id,s.maxHp,s.attack,s.defense,z.maxHp,z.attack) end o[#o+1]=t end
return table.concat(o,"\n")