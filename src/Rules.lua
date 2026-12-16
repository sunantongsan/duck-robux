local Rules = {}
Rules.grid = 6
Rules.names = {hq="บ้านผู้พัน", pump="บ่อน้ำผึ้ง", tank="ถังน้ำผึ้ง", camp="ค่ายทหาร", tower="ป้อมหนังสติ๊ก"}
local caps = {
    {2,1,1},{2,1,2},{2,1,2},{3,1,2},{3,2,3},
    {3,2,3},{4,2,4},{4,3,4},{4,3,5},{4,3,5}
}
local upgrades = {150,350,750,1200,2000,3200,4800,7000,10000}
local function building(kind,x,y)
    return {kind=kind,x=x,y=y,level=1}
end
function Rules.new(now)
    return {version=1,honey=1500,gems=0,medals=0,troopLevel=1,firstWin=false,readyAt=0,
        lastTick=now,buildings={building("hq",3,3),building("camp",5,3),building("tank",2,4),
        building("pump",2,2)}}
end
function Rules.count(s,kind)
    local count=0
    for _,b in ipairs(s.buildings) do
        if b.kind==kind then count=count+1 end
    end
    return count
end
function Rules.capacity(s)
    local capacity=0
    for _,b in ipairs(s.buildings) do
        if b.kind=="tank" then capacity=capacity+3000*b.level end
    end
    return capacity
end
function Rules.rate(s)
    local rate=0
    for _,b in ipairs(s.buildings) do
        if b.kind=="pump" then rate=rate+150*b.level end
    end
    return rate
end
function Rules.collect(s,now)
    local dt=math.max(0,now-s.lastTick)
    s.honey=math.min(Rules.capacity(s),s.honey+dt*Rules.rate(s)/60)
    s.lastTick=math.max(now,s.lastTick)
end
function Rules.limit(s,kind)
    local row=caps[s.buildings[1].level]
    return ({pump=row[1],tank=row[2],tower=row[3],camp=1,hq=1})[kind]
end
function Rules.site(s,x,y,except)
    if type(x)~="number" or type(y)~="number" or x%1~=0 or y%1~=0
        or x<1 or y<1 or x>Rules.grid or y>Rules.grid then return false end
    for i,b in ipairs(s.buildings) do
        if i~=except and b.x==x and b.y==y then return false end
    end
    return true
end
function Rules.buildPrice(s,kind)
    if kind=="pump" and Rules.count(s,"pump")==1 then return 0 end
    return ({pump=600,tank=450,tower=500})[kind]
end
-- Older bases already own a slingshot. Teach with that tower and keep the layout.
function Rules.lesson(s)
    if not s.guideReplay and (s.guideDone or s.firstWin or s.medals>0 or s.buildings[1].level>1) then return nil end
    if Rules.count(s,"tower")==0 then return "tower" end
    if not s.guideDemoSeen then return "demo" end
    return (s.guideDucks or 0)>0 and "raid" or "train"
end
function Rules.guideSite(s)
    if Rules.site(s,4,2) then return 4,2 end
    for y=1,Rules.grid do
        for x=1,Rules.grid do
            if Rules.site(s,x,y) then return x,y end
        end
    end
end
function Rules.endGuide(s)
    s.guideDone=true
    s.guideReplay=nil
    s.guideDucks=nil
end
function Rules.replayGuide(s)
    s.guideReplay=true
    s.guideDemoSeen=nil
    s.guideDucks=nil
end
function Rules.recruit(s)
    local lesson=Rules.lesson(s)
    if lesson~="train" and lesson~="raid" then return false end
    s.guideDucks=math.min(4,(s.guideDucks or 0)+1)
    return true
end
function Rules.build(s,kind,x,y)
    local price=Rules.buildPrice(s,kind)
    if kind=="tower" and Rules.lesson(s)=="tower" then price=0 end
    if not price or Rules.count(s,kind)>=Rules.limit(s,kind) then return false,"สร้างครบตามระดับฐานแล้ว" end
    if not Rules.site(s,x,y) then return false,"เลือกช่องว่างในฐาน" end
    if s.honey<price then return false,"น้ำผึ้งไม่พอ" end
    s.honey=s.honey-price
    table.insert(s.buildings,building(kind,x,y))
    return true
end
function Rules.move(s,i,x,y)
    local b=s.buildings[i]
    if not b or not Rules.site(s,x,y,i) then return false,"เลือกช่องว่างในฐาน" end
    b.x,b.y=x,y
    return true
end
function Rules.upgradePrice(b)
    if b.level>=10 then return nil end
    return upgrades[b.level]*(b.kind=="hq" and 2 or 1)
end
function Rules.upgrade(s,i)
    local b=s.buildings[i]
    if not b then return false end
    local price=Rules.upgradePrice(b)
    if not price then return false,"ถึงระดับสูงสุดแล้ว" end
    if b.kind~="hq" and b.level>=s.buildings[1].level then return false,"อัปบ้านผู้พันก่อน" end
    if s.honey<price then return false,"น้ำผึ้งไม่พอ" end
    s.honey=s.honey-price
    b.level=b.level+1
    return true
end
function Rules.troopPrice(s)
    return ({20,60,120,180,240,300,360,420,480})[s.troopLevel]
end
function Rules.upTroop(s)
    local camp=s.buildings[2]
    if s.troopLevel>=camp.level then return false,"อัปค่ายทหารก่อน" end
    local price=Rules.troopPrice(s)
    if not price or s.gems<price then return false,"เพชรไม่พอ" end
    s.gems=s.gems-price
    s.troopLevel=s.troopLevel+1
    return true
end
-- A deployed squad is consumed once. Its replacement trains while the player fights.
function Rules.start(s,now)
    if now<s.readyAt then return nil,"กองสำรองกำลังฝึก" end
    s.readyAt=now+15
    local targets={}
    for _,v in ipairs({{"hq",3,3,60},{"tower",2,2,40},{"tower",4,2,40},{"tank",2,4,30},{"camp",4,4,30}}) do
        table.insert(targets,{kind=v[1],x=v[2],y=v[3],hp=v[4],max=v[4]})
    end
    local guided=Rules.lesson(s)=="raid"
    local ducks=guided and s.guideDucks or 4
    return {waiting=guided,ducks=ducks,ends=now+45,targets=targets,target=2,ticks=0,health=105+15*s.troopLevel,
        attack=8+2*s.troopLevel+(guided and (ducks-1)*2 or 0),stars=0}
end
function Rules.deploy(r,x,y,now)
    if not r.waiting or type(x)~="number" or type(y)~="number" or x%1~=0 or y%1~=0
        or x<1 or y<1 or x>Rules.grid or y>Rules.grid then return false end
    if x~=1 and y~=1 and x~=Rules.grid and y~=Rules.grid then return false end
    r.waiting=false
    r.spawnX,r.spawnY=x,y
    r.ends=now+45
    return true
end
function Rules.focus(r,i)
    if not r.waiting and r.targets[i] and r.targets[i].hp>0 then r.target=i return true end
    return false
end
function Rules.step(r,now)
    if r.waiting then return false end
    if now>=r.ends then return true end
    if r.target==0 then return false end
    local b=r.targets[r.target]
    b.hp=math.max(0,b.hp-r.attack)
    r.ticks=r.ticks+1
    local hp,activeTowers,nextTarget=0,0,0
    for i,t in ipairs(r.targets) do
        hp=hp+t.hp
        if t.hp>0 then
            if nextTarget==0 then nextTarget=i end
            if t.kind=="tower" then activeTowers=activeTowers+1 end
        end
    end
    r.health=math.max(0,r.health-2-activeTowers*2)
    r.stars=math.floor((200-hp)/50)+(r.targets[1].hp==0 and 1 or 0)
    if b.hp==0 then r.target=nextTarget end
    return hp==0 or r.health==0
end
function Rules.finish(s,r)
    s.medals=s.medals+r.stars
    local gems=r.stars
    if r.stars==5 and not s.firstWin then
        s.firstWin=true
        gems=gems+20
    end
    s.gems=s.gems+gems
    return gems
end
return Rules
