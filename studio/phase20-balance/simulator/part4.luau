local SIM=_G.SIM
SIM.rows={Common={118,31},Uncommon={121,29},Rare={125,28},Epic={130,26.5},Legendary={136,27},Mythic={143,25.5},Villain={152,32},Exotic={157,27.5},Ancient={168,24},Exclusive={168,24}}
local defs={Common=25,Uncommon=26.5,Rare=28,Epic=30,Legendary=31.5,Mythic=33.5,Villain=35,Exotic=35.5,Ancient=38,Exclusive=38}
local k={Common=0,Uncommon=1,Rare=2,Epic=3,Legendary=4,Mythic=5,Villain=5.7,Exotic=6,Ancient=7,Exclusive=7}
function SIM.tuning(p)
 local rows,sp={},{} for n,r in p.rows or SIM.rows do rows[#rows+1]=("%s={hp=%f,attack=%f,defense=%f,critical=%f,resistance=%f}"):format(n,r[1],r[2],defs[n],8+2*k[n],0.02+0.02*k[n]) end
 for id in SIM.tier do local o=p.own[id] sp[#sp+1]=("%s={%f,%f,%f}"):format(id,o[1],o[2],o[3]) end
 local add="\nTuning.pets={pivot=100,growth={hp="..p.gh..",attack="..p.ga..",defense="..(p.gd or 0).."},biome={},rarity={"..table.concat(rows,",").."},species={"..table.concat(sp,",").."}}\nfunction Tuning.critical(s,row) if row.damage<=0 then return 0 end return math.clamp(math.round(Tuning.pets.rarity[if s.villainOnly then 'Villain' else s.rarity].critical+(row.crit-14)*.6),1,45) end\nreturn Tuning"
 return (game.ReplicatedStorage.Shared.Config.BalanceTuning.Source:gsub("return Tuning%s*$",function() return add end)) end
local off={Desert=.1,Ice=.2,Kingdom=.3} for id,s in SIM.b0.Config.Species do local b=s.biome and off[s.biome] or 0 SIM.tier[id]=(k[if s.villainOnly then "Villain" else s.rarity])+b end
local p={gh=.014,ga=.0015} local box,it=SIM.fit(p,.5,60,15) SIM.P=p
local o={"it "..it,SIM.report(box)}
for _,n in {"Starter","Common","Uncommon","Rare","Epic","Legendary","Mythic","Villain","Exotic","Ancient","Exclusive"} do local t=n..": " for _,id in SIM.byRarity[n] do t..=("%s %.2f "):format(id,p.own[id][1]) end o[#o+1]=t end
return table.concat(o,"\n")