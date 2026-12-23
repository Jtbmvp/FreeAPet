local SIM=_G.SIM
SIM.arch={Glimmouse={1.06,.9},Plazadillo={.9,1.25},Spoutle={1,1},AcornSquirrel={1.08,.85},RunningCactus={1,1.1},Tusklet={.95,1.15},CobbleRat={1.1,.8},HoppingMushroom={.92,1},BallScorpion={1.02,1.15},SnowHorn={1,1.1},NightCrow={1.1,.8},BranchDeer={1.02,1},SunCamel={.95,1.1},FrostClaw={1.04,1.05},AshenHound={1.08,.9},EmeraldMantis={1.12,.8},EmberLizard={1.08,.9},SilverwardBear={.92,1.2},DreadOwl={1.1,.85},SpiritWolf={1.06,.9},SandWyrm={1,1.1},SaberTooth={1.12,.85},PhantomSteed={1.06,.95},MoonKitsune={1.02,.9},EclipseSphinx={1,1.1},Valkyra={.98,1},RuinedDragon={1.05,1.05},TwilightGolem={.92,1.3},MirageDjinn={1.06,.85},Behemoth={.94,1.3},Vespernox={1.04,.95},ElderTreeSeraph={.94,1.1},AnubisSovereign={1.06,1},Oblivion={1.04,.9},FallenGargoyle={.96,1.3},Krampus={1.02,1},Carnivex={1.05,.95},Pharaodile={.98,1.15},SnowGolem={.94,1.3},CursedJester={1.08,.8}}
local tierOf={Common=0,Starter=0,Uncommon=1,Rare=2,Epic=3,Legendary=4,Mythic=5,Villain=5.7,Exotic=6,Ancient=7,Exclusive=7}
SIM.ids,SIM.tier={}, {} for k,l in SIM.byRarity do for _,id in l do SIM.ids[#SIM.ids+1]=id SIM.tier[id]=tierOf[k] end end table.sort(SIM.ids)
function SIM.fit(p,step,seconds,level)
 p.own={} for id,a in SIM.arch do p.own[id]={1,a[1],a[2]} end
 local box=SIM.cand(p) local sp=box.req(game.ReplicatedStorage.Shared.Config.BalanceTuning).pets.species
 local rng=Random.new(9) local roll=function() return rng:NextNumber() end
 local t0,it,n=os.clock(),0,#SIM.ids
 while os.clock()-t0<seconds do it+=1
  local g={} for _,id in SIM.ids do g[id]=0 end
  for i=1,n do for j=i+1,n do local a,b=SIM.ids[i],SIM.ids[j]
    local pol=if (i+j+it)%2==0 then "smart" else "ai"
    local w=SIM.fight(box,{{a,level}},{{b,level}},pol,pol,roll)
    local e=1/(1+math.exp(-step*(SIM.tier[a]-SIM.tier[b])))
    local d=e-(if w then 1 else 0) g[a]+=d g[b]-=d end end
  local lr=.9/(n)*math.max(.25,1/(1+it/14))
  for id,d in g do sp[id][1]=math.clamp(sp[id][1]*math.exp(d*lr),.4,2.6) end
  task.wait() end
 for id,v in sp do p.own[id]={v[1],v[2],v[3]} end
 return SIM.cand(p),it end
function SIM.report(box,extra) local t="" for _,pol in {"smart","ai"} do
  local e=SIM.group(box,"Ancient",15,"Common",15,40,pol) local d=SIM.group(box,"Ancient",1,"Common",30,40,pol)
  local _,r1=SIM.group(box,"Common",3,"Common",3,20,pol) local _,r2=SIM.group(box,"Epic",15,"Epic",15,20,pol) local _,r3=SIM.group(box,"Ancient",28,"Ancient",28,20,pol)
  t..=("%s: AvC %.3f A1C30 %.2f ttk %.1f/%.1f/%.1f || "):format(pol,e,d,r1,r2,r3) end return t end
local out={}
for _,c in {{.86,1.5,.015,.002,118},{.95,1.5,.015,.002,118},{.86,1.5,.013,.001,125}} do
 local p={hp=c[5],h=1.2,at=30,a=c[1],df=25,d=c[2],gh=c[3],ga=c[4]}
 local box,it=SIM.fit(p,.52,24,15) SIM.last=p SIM["p"..#out+1]=p
 local mean={} for id,v in p.own do local t=SIM.tier[id] mean[t]=mean[t] or {0,0} mean[t][1]+=v[1]*p.hp*p.h^(t/7) mean[t][2]+=1 end
 local m="" for _,t in {0,1,2,3,4,5,5.7,6,7} do m..=("%d "):format(mean[t][1]/mean[t][2]) end
 out[#out+1]=("a%.2f gh%.3f it%d "):format(c[1],c[3],it)..SIM.report(box).." HP "..m end
return table.concat(out,"\n")