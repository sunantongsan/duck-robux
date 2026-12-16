local C=require(script.Parent.Catalog)
local B=C.buildings
local Rules={grid=40}
local starters={{"hq",18,18},{"honeypump",14,17},{"veggieblender",23,18},{"honeyjar",15,21},{"veggiejar",22,22},{"camp",13,23},{"barracks",18,23}}
function Rules.new(now)
    local s={version=2,buildings={},lastTick=now,honey=1200,veggie=1200,syrup=0,gems=250,medals=0,builders=2,army={fork=8},stage=1,best={}}
    for _,v in ipairs(starters) do
        table.insert(s.buildings,{kind=v[1],x=v[2],y=v[3],level=1})
    end
    return s
end
function Rules.count(s,k)
    local n=0
    for _,b in ipairs(s.buildings) do if b.kind==k then n=n+1 end end
    return n
end
function Rules.site(s,k,x,y,ignore)
    local d=B[k]
    if not d or type(x)~="number" or type(y)~="number" or x%1~=0 or y%1~=0 or x<1 or y<1 or x+d.size>39 or y+d.size>39 then return false end
    for i,b in ipairs(s.buildings) do
        local z=B[b.kind].size
        if i~=ignore and x<b.x+z and b.x<x+d.size and y<b.y+z and b.y<y+d.size then return false end
    end
    return true
end
function Rules.nearest(s,k,x,y,ignore)
    for r=0,40 do
        for dy=-r,r do
            for dx=-r,r do
                if (math.abs(dx)==r or math.abs(dy)==r) and Rules.site(s,k,x+dx,y+dy,ignore) then return x+dx,y+dy end
            end
        end
    end
end
function Rules.migrate(old,now)
    if old.version==2 then return old end
    local s=Rules.new(now)
    s.buildings={}
    local kinds={hq="hq",pump="honeypump",tank="honeyjar",camp="barracks",tower="slingshot"}
    for _,b in ipairs(old.buildings) do
        local k=assert(kinds[b.kind])
        local x,y=Rules.nearest(s,k,18+(b.x-3)*4,18+(b.y-3)*4)
        table.insert(s.buildings,{kind=k,x=x,y=y,level=b.level})
    end
    for _,v in ipairs(starters) do
        if Rules.count(s,v[1])==0 then
            local x,y=Rules.nearest(s,v[1],v[2],v[3])
            table.insert(s.buildings,{kind=v[1],x=x,y=y,level=1})
        end
    end
    s.honey,s.medals,s.gems=old.honey,old.medals,old.gems
    s.guideDone=old.guideDone or old.firstWin or old.medals>0
    s.army.fork=math.max(8,old.guideDucks or 0)
    s.legacyTroopLevel=old.troopLevel
    return s
end
function Rules.capacity(s,r)
    local n=r=="syrup" and 0 or 1500*1.4^(s.buildings[1].level-1)
    for _,b in ipairs(s.buildings) do
        local d=B[b.kind]
        if b.level>0 and d.kind=="store" and d.store==r then n=n+d.cap*1.7^(b.level-1) end
    end
    return math.floor(n+.5)
end
function Rules.collect(s,now)
    if now<s.lastTick then return end
    local income={}
    for _,b in ipairs(s.buildings) do
        local d=B[b.kind]
        local function accrue(level,dt)
            if d.make and level>0 and dt>0 then income[d.make]=(income[d.make] or 0)+dt*d.rate*1.4^(level-1)/3600 end
        end
        if b.finish and b.finish<=now then
            accrue(b.level,math.max(0,b.finish-s.lastTick))
            b.level=b.level+1
            accrue(b.level,now-math.max(b.finish,s.lastTick))
            b.finish=nil
        else
            accrue(b.level,now-s.lastTick)
        end
    end
    for r,n in pairs(income) do s[r]=math.max(s[r],math.min(Rules.capacity(s,r),s[r]+n)) end
    s.lastTick=now
end
function Rules.limit(s,k)
    local m=B[k].max
    return type(m)=="number" and m or m[math.min(#m,s.buildings[1].level)]
end
function Rules.price(s,k,lv)
    if k=="workshop" and lv==1 then return "gems",({[3]=600,[4]=1200,[5]=2400,[6]=4800,[7]=9600})[s.builders+1] end
    return B[k].res,B[k].prices[lv]
end
local function charge(s,k,lv,now)
    local busy=0
    for _,b in ipairs(s.buildings) do if b.finish then busy=busy+1 end end
    local duration=B[k].times[lv]
    if k=="workshop" and lv==1 then duration=0 end
    if duration>0 and busy>=s.builders then return nil,"เป็ดช่างไม่ว่าง" end
    local r,cost=Rules.price(s,k,lv)
    if not cost or s[r]<cost then return nil,"ทรัพยากรไม่พอ" end
    s[r]=s[r]-cost
    return duration>0 and now+duration or false
end
function Rules.build(s,k,x,y,now)
    if not B[k] or Rules.count(s,k)>=Rules.limit(s,k) then return false,"สร้างครบแล้ว อัปบ้านเป็ดก่อน" end
    if not Rules.site(s,k,x,y) then return false,"ตำแหน่งนี้วางไม่ได้" end
    local finish,msg=charge(s,k,1,now)
    if finish==nil then return false,msg end
    table.insert(s.buildings,{kind=k,x=x,y=y,level=finish and 0 or 1,finish=finish or nil})
    if k=="workshop" then s.builders=s.builders+1 end
    return true,"วางแล้ว"
end
function Rules.move(s,i,x,y)
    local b=s.buildings[i]
    if not b or not Rules.site(s,b.kind,x,y,i) then return false,"ตำแหน่งนี้วางไม่ได้" end
    b.x,b.y=x,y
    return true,"ย้ายแล้ว"
end
function Rules.upgrade(s,i,now)
    local b=s.buildings[i]
    if not b or b.finish then return false,"อาคารกำลังก่อสร้าง" end
    if b.level>=B[b.kind].levelCaps[s.buildings[1].level] then return false,"ถึงระดับสูงสุดของฐานนี้แล้ว" end
    local finish,msg=charge(s,b.kind,b.level+1,now)
    if finish==nil then return false,msg end
    if finish then b.finish=finish else b.level=b.level+1 end
    return true,"อัปเกรดแล้ว"
end
function Rules.housing(s)
    local used,max,level=0,0,0
    for k,n in pairs(s.army) do used=used+C.units[k].space*n end
    for _,b in ipairs(s.buildings) do
        if b.kind=="camp" and b.level>0 then max=max+20+5*(b.level-1) end
        if b.kind=="barracks" then level=math.max(level,b.level) end
    end
    return used,max,level
end
function Rules.train(s,k)
    local u=C.units[k]
    local used,max,lv=Rules.housing(s)
    if not u or u.hidden or not u.cost or (u.unlock or 1)>lv then return false,"อัปเลเวลลานฝึกเป็ดก่อน" end
    if used+u.space>max then return false,"ค่ายพักเต็ม" end
    if s[u.res]<u.cost then return false,"ทรัพยากรไม่พอ" end
    s[u.res]=s[u.res]-u.cost
    s.army[k]=(s.army[k] or 0)+1
    s.trained=true
    return true,"เข้ากองทัพแล้ว"
end
function Rules.lesson(s)
    if s.guideDone then return nil end
    if Rules.count(s,"slingshot")==0 then return "เปิด สร้าง แล้ววางหนังสติ๊กยักษ์บนพื้นที่สีเขียว" end
    if not s.trained then return "แตะ กองทัพ แล้วฝึกเป็ดส้อม" end
    return "แตะ บุก เลือกฐานแมว แล้วแตะพื้นที่นอกฐานเพื่อปล่อยเป็ด"
end
return Rules
