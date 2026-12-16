local R=dofile("src/Rules.lua")
local s=R.new(100)
assert(R.rate(s)==150 and R.capacity(s)==3000)
assert(not R.build(s,"pump",3,3))
assert(R.build(s,"pump",4,4) and s.honey==1500 and R.rate(s)==300)
assert(not R.build(s,"pump",1,1))
R.collect(s,160)
assert(s.honey==1800)
R.collect(s,160)
assert(s.honey==1800)
R.collect(s,10000)
assert(s.honey==3000)
assert(not R.move(s,2,3,3))
assert(R.move(s,2,6,6) and not R.move(s,2,7,6))
assert(not R.upgrade(s,2))
assert(R.upgrade(s,1) and R.upgrade(s,2))
local before=s.honey
local r=assert(R.start(s,10000))
assert(not R.start(s,10001) and s.honey==before)
assert(not R.focus(r,6) and R.focus(r,2))
local completed=false
for tick=1,44 do
    if tick==6 then R.focus(r,3) end
    if R.step(r,10000+tick) then completed=true break end
end
assert(completed and r.stars==5)
assert(R.finish(s,r)==25 and s.gems==25)
assert(R.upTroop(s) and s.gems==5 and s.troopLevel==2)
assert(not R.upTroop(s))
assert(R.finish(s,r)==5)
local idle=assert(R.start(s,10060))
assert(R.step(idle,10105) and idle.stars==0)
local partial=assert(R.start(s,10120))
assert(R.focus(partial,1))
for t=1,5 do R.step(partial,10120+t) end
assert(partial.stars==2)
print("PASS: placement, production, caps, camp gating, free squad, focus, timeout, five-star raid, reward, troop upgrade")

-- A new player builds a real tower, recruits, and chooses when and where to deploy.
local beginner=R.new(0)
assert(R.lesson(beginner)=="tower")
assert(not R.build(beginner,"tower",3,3))
local x,y=R.guideSite(beginner)
assert(R.build(beginner,"tower",x,y) and beginner.honey==1500)
assert(R.lesson(beginner)=="demo" and not R.recruit(beginner))
assert(not R.build(beginner,"tower",1,1))
beginner.guideDemoSeen=true
assert(R.lesson(beginner)=="train")
for n=1,5 do assert(R.recruit(beginner) and beginner.guideDucks==math.min(n,4)) end
assert(R.lesson(beginner)=="raid")
local practice=assert(R.start(beginner,30))
assert(practice.waiting and practice.ducks==4)
assert(not R.step(practice,300) and practice.stars==0 and practice.ticks==0)
assert(not R.deploy(practice,3,3,310) and not R.deploy(practice,7,1,310))
assert(R.deploy(practice,6,3,310) and not R.deploy(practice,1,1,311))
assert(practice.ends==355 and practice.spawnX==6 and practice.spawnY==3)
for now=311,355 do if R.step(practice,now) then break end end
assert(practice.stars==5)
assert(R.finish(beginner,practice)==25)
R.endGuide(beginner)
assert(R.lesson(beginner)==nil)
local count=#beginner.buildings
R.replayGuide(beginner)
assert(R.lesson(beginner)=="demo" and #beginner.buildings==count)
R.endGuide(beginner)
assert(R.lesson(beginner)==nil and beginner.gems==25)
local saved=R.new(1)
saved.medals=2
assert(R.lesson(saved)==nil)
saved.medals=0
assert(R.build(saved,"tower",4,2) and R.lesson(saved)=="demo")
print("PASS: tutorial placement, existing tower, capped recruits, deploy, replay, skip and veteran saves")
