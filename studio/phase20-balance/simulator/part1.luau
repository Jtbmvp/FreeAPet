local SIM={} _G.SIM=SIM
local base=getfenv()
function SIM.box(over)
 local cache={} local box={}
 local function req(inst)
  if type(inst)~="userdata" and typeof(inst)~="Instance" then error("bad require") end
  if cache[inst]~=nil then return cache[inst] end
  local src=(over and (over[inst:GetFullName()] or over[inst.Name])) or inst.Source
  local fn,err=loadstring(src,"="..inst.Name) if not fn then error(err) end
  setfenv(fn,setmetatable({require=req,script=inst},{__index=base}))
  local r=fn() cache[inst]=r return r end
 box.req=req
 local C=game.ServerScriptService.Server.Combat
 box.Combat,box.Balance,box.AI,box.Effects=req(C.Combat),req(C.Balance),req(C.WildAI),req(C.Effects)
 box.Registry=req(game.ReplicatedStorage.Shared.Combat.Registry) box.Config=req(game.ReplicatedStorage.Shared.Config)
 return box end
local function negs(rules,p,id) for _,e in p.effects do if e.id==id then return e.stacks end end return 0 end
-- the careful player: best expected value, 12% of the choices are the ordinary AI's
function SIM.smart(box,a,t,roll)
 local C,B,E=box.Combat,box.Balance,box.Effects
 local prompt=C.prompt(a)
 if prompt~="act" or roll()<.12 then return box.AI.choose(a,t,roll) end
 local me,foe=C.active(a),C.active(t)
 local best,bv=nil,-1
 for i,m in me.moves do
  if C.legal(a,t,{kind="move",index=i},false) then
   local v=0
   if m.damage>0 then
    local d=B.damage(E.stat(me,"Attack"),E.stat(foe,"Defense"),me.stats.pivot,m.damage,false)*(1+m.crit/100)
    if d>=foe.hp then v=10-m.cost/100 else v=d/foe.stats.maxHp end end
   for _,e in m.effects do
    if e.kind=="heal" then local miss=1-me.hp/me.stats.maxHp v+=if miss>e.percent/100 and me.hp/me.stats.maxHp<.6 then e.percent/100*1.05 else 0
    elseif e.kind=="modifier" then local st=negs(nil,if e.target=="enemy" then foe else me,e.id) if st==0 and foe.hp/foe.stats.maxHp>.5 then v+=math.abs(e.percent)/100*.35 end
    else local r=E.rules[e.status] local st=negs(nil,foe,e.status) local ch=(e.chance or 100)/100*(1-E.resistance(foe,e.status))
     if r.periodic then if st<r.limit then v+=ch*r.periodic/100*e.turns end elseif st==0 then v+=ch*(if r.skip then .14*e.turns else .03*e.turns) end end end
   if m.cost>15 then v-=(m.cost-15)*.0015*(1.5-me.energyPct/100) end
   if v>bv then best,bv=i,v end
  end end
 if not best then return box.AI.choose(a,t,roll) end
 return {kind="move",index=best} end
-- one fight. teams: lists of {species,level}. opt: pvp, items(n heals), stats(pet) hook for side 2
function SIM.fight(box,ta,tb,pa,pb,roll,opt)
 local C=box.Combat opt=opt or {}
 local function actor(id,side,t) local team={} for i,r in t do team[i]=C.pet(id.."."..i,r[1],r[2],opt.pvp==true) end return {id=id,side=side,active=1,team=team} end
 local A,B=actor(1,1,ta),actor(2,2,tb)
 if opt.boss then opt.boss(B.team[1]) B.team[1].hp=B.team[1].stats.maxHp end
 local heals=opt.items or 0
 local cur,oth,pc,po=A,B,pa,pb if roll()<(opt.first or .5) then cur,oth,pc,po=B,A,pb,pa end
 local turns=0
 while turns<240 do
  local p=C.prompt(cur) local act
  if p=="exhausted" then return cur==B,turns/2,A,B end
  if p=="skip" or p=="pass" then act={kind=p} elseif p=="replace" or p=="switch" then act=box.AI.choose(cur,oth,roll)
  else
   local me=C.active(cur)
   if cur==A and heals>0 and me.hp/me.stats.maxHp<.35 then heals-=1 local ev={} 
     local ap=C.prepareItem(cur,{kind="item",itemId="Potion",index=cur.active},function() return {heal=opt.heal or 30,consume=function() return true end,consumesTurn=true} end)
     if ap then C.resolve(cur,oth,{kind="item"},roll,{commitItem=ap}) act=false end end
   if act==nil then act=if pc=="smart" then SIM.smart(box,cur,oth,roll) else box.AI.choose(cur,oth,roll) end end
  if act then local _,r=C.resolve(cur,oth,act,roll) if r=="replacement" then continue end end
  if C.prompt(oth)=="exhausted" then return oth==B,(turns+1)/2,A,B end
  if C.prompt(cur)=="exhausted" then return cur==B,(turns+1)/2,A,B end
  turns+=1 cur,oth,pc,po=oth,cur,po,pc end
 return false,120,A,B,true end
function SIM.many(box,ta,tb,n,pa,pb,opt,seed)
 local rng=Random.new(seed or 1) local roll=function() return rng:NextNumber() end
 local w,r,cap=0,0,0 for i=1,n do local a,t,_,_,c=SIM.fight(box,ta,tb,pa or "smart",pb or "smart",roll,opt) if a then w+=1 end if c then cap+=1 end r+=t if i%60==0 then task.wait() end end
 return w/n,r/n,cap end
SIM.byRarity={} 
local b0=SIM.box() SIM.b0=b0
for id,s in b0.Config.Species do local k=if s.villainOnly then "Villain" elseif s.starter then "Starter" else s.rarity SIM.byRarity[k]=SIM.byRarity[k] or {} table.insert(SIM.byRarity[k],id) end
for _,l in SIM.byRarity do table.sort(l) end
local t=os.clock() local o={}
local w,r=SIM.many(b0,{{"ElderTreeSeraph",10}},{{"AcornSquirrel",10}},300) o[#o+1]=("ancient v common L10 smart %.3f rounds %.1f"):format(w,r)
w,r=SIM.many(b0,{{"ElderTreeSeraph",1}},{{"AcornSquirrel",30}},300) o[#o+1]=("ancient L1 v common L30 %.3f rounds %.1f"):format(w,r)
w,r=SIM.many(b0,{{"AcornSquirrel",10}},{{"CobbleRat",10}},300) o[#o+1]=("common mirror %.3f rounds %.1f"):format(w,r)
w,r=SIM.many(b0,{{"ElderTreeSeraph",28}},{{"FallenGargoyle",28}},300) o[#o+1]=("ancient mirror L28 %.3f rounds %.1f"):format(w,r)
o[#o+1]="time "..(os.clock()-t)
for k,l in SIM.byRarity do o[#o+1]=k..": "..table.concat(l,",") end
return table.concat(o,"\n")