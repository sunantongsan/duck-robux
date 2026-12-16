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

-- A returning beginner can finish both steps without picking a tile or an enemy.
local starter=R.new(0)
assert(R.lesson(starter)=="well")
assert(R.move(starter,2,4,4))
local x,y=R.wellSite(starter)
assert(R.site(starter,x,y))
assert(R.build(starter,"pump",x,y) and starter.honey==1500)
assert(R.wellSite(starter)==nil and R.lesson(starter)=="raid")
local training=assert(R.start(starter,1))
for now=2,45 do if R.step(training,now) then break end end
assert(training.stars==5 and R.finish(starter,training)==25)
assert(R.lesson(starter)==nil)
local existing=R.new(0)
existing.medals=2
assert(R.lesson(existing)==nil)
existing.medals=0
existing.guideDone=true
assert(R.lesson(existing)==nil)
print("PASS: guided well placement, existing saves, automatic first raid and reward")
