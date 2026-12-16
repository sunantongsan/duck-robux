-- Standalone data and simulation checks; run from the repository root with texlua.
local C=dofile("src/Catalog.lua")
script={Parent={Catalog="catalog",Rules="rules"}}
package.loaded.catalog=C
local R=dofile("src/Rules.lua")
package.loaded.rules=R
local Battle=dofile("src/Battle.lua")
local s=R.new(100)
assert(#s.buildings==7 and R.grid==40 and s.army.fork==8)
assert(R.capacity(s,"honey")==3000 and R.capacity(s,"veggie")==3000)
assert(not R.build(s,"slingshot",18,18,100) and s.honey==1200)
assert(R.build(s,"slingshot",16,14,100) and s.honey==950)
assert(s.buildings[8].level==0 and s.buildings[8].finish==108)
assert(R.upgrade(s,7,100))
assert(not R.build(s,"slingshot",12,12,100))
R.collect(s,110)
assert(s.buildings[8].level==1 and not s.buildings[8].finish)
assert(R.move(s,8,13,12) and not R.move(s,8,17,18))
assert(R.train(s,"fork") and s.army.fork==9)
assert(not R.train(s,"sling"))
local old={version=1,honey=3400,gems=12,medals=4,guideDone=true,buildings={{kind="hq",x=3,y=3,level=2},{kind="camp",x=5,y=3,level=2},{kind="tank",x=2,y=4,level=1},{kind="pump",x=2,y=2,level=1}}}
local m=R.migrate(old,0)
assert(m.honey==3400 and m.gems==12 and m.medals==4 and m.buildings[2].kind=="barracks")
for i,b in ipairs(m.buildings) do assert(R.site(m,b.kind,b.x,b.y,i)) end
assert(R.migrate(m,100)==m)
local r=assert(Battle.start(s,1))
assert(not Battle.step(s,r,10) and r.time==180)
assert(not Battle.deploy(s,r,"fork",20,20))
assert(Battle.deploy(s,r,"fork",15,10) and s.army.fork==8)
for i=1,100 do Battle.step(s,r,.15) end
assert(r.time<166 and r.units[1].x~=15 and r.units[1].hp<r.units[1].max)
assert(not Battle.start(s,2))
for _,b in ipairs(r.targets) do b.hp=0 end
assert(Battle.step(s,r,.15) and r.stars==3)
local money=s.gems
Battle.finish(s,r)
assert(s.stage==2 and s.gems==money+3 and s.best["1"]==3)
local r2=assert(Battle.start(s,2))
assert(not Battle.deploy(s,r2,"fork",20,20))
local r3=assert(Battle.start(s,1))
r3.stars=2
Battle.finish(s,r3)
assert(s.gems==money+3)
for i=1,60 do
    s.stage=i
    local raid=assert(Battle.start(s,i))
    assert(raid.targets[1].kind=="hq" and #raid.targets>=6)
end
print("Store catalogue, migration, placement, builder timing, recruitment, all 60 layouts and raid scoring passed")
local attacker=R.new(100)
local other=R.new(100)
local op={id=42,name="Rival",buildings=other.buildings,honey=500,veggie=800,syrup=0}
local duel=assert(Battle.start(attacker,1,op))
assert(duel.scouting and duel.opponent=="Rival" and #duel.targets==7)
assert(not Battle.deploy(attacker,duel,"fork",8,12))
duel.scouting=nil
assert(Battle.deploy(attacker,duel,"fork",8,12))
for _,b in ipairs(duel.targets) do b.hp=0 end
assert(Battle.step(attacker,duel,.15) and duel.stars==5)
Battle.finish(attacker,duel)
assert(attacker.medals==5 and attacker.stage==1 and not attacker.best["1"])
local lesson=R.new(0)
local training=Battle.start(lesson,1)
for i=1,8 do assert(Battle.deploy(lesson,training,"fork",21,12)) end
for i=1,1250 do if Battle.step(lesson,training,.15) then break end end
assert(training.stars==3 and lesson.army.fork==0)
print("Scouting, PvP five-star scoring and the first guided raid passed")
