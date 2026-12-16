local C=require(script.Parent.Catalog)
local Rules=require(script.Parent.Rules)
local B,U=C.buildings,C.units
local Battle={}
local function rect(u,b)
    local z=B[b.kind].size
    local dx=math.max(b.x-u.x,0,u.x-b.x-z)
    local dy=math.max(b.y-u.y,0,u.y-b.y-z)
    return math.sqrt(dx*dx+dy*dy)
end
local function distance(a,b)
    return math.sqrt((a.x-b.x)^2+(a.y-b.y)^2)
end
local function outside(targets)
    local blocked,seen={},{}
    for _,b in ipairs(targets) do if b.kind=="wall" then blocked[b.x+b.y*40]=true end end
    local queue={0}
    seen[0]=true
    local i=1
    while i<=#queue do
        local k=queue[i]
        i=i+1
        local function visit(n)
            if not blocked[n] and not seen[n] then seen[n]=true queue[#queue+1]=n end
        end
        if k%40>0 then visit(k-1) end
        if k%40<39 then visit(k+1) end
        if k>=40 then visit(k-40) end
        if k<1560 then visit(k+40) end
    end
    return seen
end
function Battle.start(s,n,opponent)
    if not opponent and (type(n)~="number" or n%1~=0 or n<1 or n>s.stage or not C.maps[n]) then return nil,"ด่านยังไม่เปิด" end
    if not opponent and Rules.housing(s)==0 then return nil,"ฝึกเป็ดที่ลานฝึกก่อน" end
    local r={stage=n,targets={},units={},cats={},stars=0,pct=0,time=180,taken={},loot={},shots={},serial=0}
    local function add(k,x,y,lv)
        local hp=math.floor(B[k].hp*1.2^(lv-1)+.5)
        table.insert(r.targets,{kind=k,x=x,y=y,level=lv,hp=hp,max=hp,cool=0})
    end
    if opponent then
        r.opponent=opponent.name
        r.opponentId=opponent.id
        r.scouting=true
        for _,b in ipairs(opponent.buildings) do
            if B[b.kind] and b.level>0 then add(b.kind,b.x,b.y,b.level) end
        end
    else
        for idx,x,y,lv in C.maps[n]:gmatch("(%d+),(%d+),(%d+),(%d+)") do
            add(C.order[tonumber(idx)],tonumber(x),tonumber(y),tonumber(lv))
        end
    end
    r.outside=outside(r.targets)
    for _,res in ipairs({"honey","veggie","syrup"}) do
        local total=res=="syrup" and (n>=8 and n*40 or 0) or 2500+n*1800
        if opponent then total=math.floor((opponent[res] or 0)*.15) end
        local sum=0
        for i,b in ipairs(r.targets) do
            local d=B[b.kind]
            r.loot[i]=r.loot[i] or {}
            local w=b.kind=="hq" and .15 or d.store==res and 1 or d.make==res and .25 or 0
            r.loot[i][res]=w
            sum=sum+w
        end
        for _,v in ipairs(r.loot) do v[res]=math.floor(total*v[res]/sum+.5) end
    end
    local function cat(k,x)
        local hp=C.cats[k].hp
        table.insert(r.cats,{kind=k,x=x,y=20,hp=hp,max=hp,cool=0})
    end
    if opponent then cat("guard_colonel",21)
    elseif n>=3 then cat(n>=10 and "cat_king" or n>=6 and "cat_pan" or "cat_spatula",21.5) end
    if not opponent and n>=5 then cat("cat_spatula",18) end
    return r
end
function Battle.deploy(s,r,k,x,y)
    if r.scouting then return false,"กดเริ่มบุกก่อน" end
    if not U[k] or (s.army[k] or 0)<1 then return false,"เลือกเป็ดที่ยังเหลือ" end
    if type(x)~="number" or type(y)~="number" or not (x>=.3 and x<=39.7 and y>=.3 and y<=39.7) then return false,"เลือกพื้นที่บนแผนที่" end
    local point={x=x,y=y}
    if not r.outside[math.floor(x)+math.floor(y)*40] then return false,"ปล่อยเป็ดนอกแนวกำแพง" end
    for _,b in ipairs(r.targets) do
        if b.hp>0 and b.kind~="wall" and rect(point,b)<1 then return false,"ปล่อยเป็ดห่างอาคารอย่างน้อย 1 ช่อง" end
    end
    s.army[k]=s.army[k]-1
    r.started=true
    local hp=U[k].hp
    table.insert(r.units,{x=x,y=y,kind=k,hp=hp,max=hp,cool=.2})
    return true
end
local function approach(u,x,y,speed,dt)
    local dx,dy=x-u.x,y-u.y
    local d=math.sqrt(dx*dx+dy*dy)
    local f=d>0 and math.min(1,speed*dt/d) or 0
    u.x,u.y=u.x+dx*f,u.y+dy*f
end
local function nearby(list,p,max,eligible)
    local best,dist=nil,max
    for _,u in ipairs(list) do
        if u.hp>0 and (not eligible or eligible(u)) then
            local d=distance(u,p)
            if d<=dist then best,dist=u,d end
        end
    end
    return best,dist
end
local function fire(r,a,b)
    r.serial=r.serial+1
    r.shots[#r.shots+1]={id=r.serial,x=a.x,y=a.y,tx=b.x,ty=b.y}
end
local function hit(u,d)
    u.hp=math.max(0,u.hp-d)
end
local function unitStep(r,u,dt)
    local def=U[u.kind]
    u.cool=u.cool-dt
    if def.heal then
        local ally,d=nearby(r.units,u,80,function(v) return v~=u and v.hp<v.max end)
        if ally then
            if d>def.range then approach(u,ally.x,ally.y,def.speed,dt)
            elseif u.cool<=0 then ally.hp=math.min(ally.max,ally.hp+def.heal) u.cool=def.rate end
            return
        end
    end
    local enemy,d=nearby(r.cats,u,4)
    if enemy and not def.heal then
        if d>def.range then approach(u,enemy.x,enemy.y,def.speed,dt)
        elseif u.cool<=0 then hit(enemy,def.dmg) fire(r,u,enemy) u.cool=def.rate end
        return
    end
    local target,score
    for _,b in ipairs(r.targets) do
        if b.hp>0 then
            local kind=B[b.kind].kind
            local v=rect(u,b)
            if b.kind=="wall" and def.pref~="wall" then v=v+100 end
            if def.pref=="defense" and kind~="defense" or def.pref=="resource" and kind~="make" and kind~="store"
                or def.pref=="wall" and kind~="wall" or def.pref=="airdef" and not B[b.kind].air then v=v+50 end
            if not score or v<score then target,score=b,v end
        end
    end
    if not target then return end
    local size=B[target.kind].size
    local tx=math.min(target.x+size,math.max(target.x,u.x))
    local ty=math.min(target.y+size,math.max(target.y,u.y))
    if rect(u,target)>def.range then
        local nextPoint={x=u.x,y=u.y}
        approach(nextPoint,tx,ty,def.speed,dt)
        if not (def.air or def.jump or def.burrow) then
            for _,b in ipairs(r.targets) do
                if b~=target and b.hp>0 and rect(nextPoint,b)<.12 then target=b break end
            end
        end
        if rect(u,target)>def.range then u.x,u.y=nextPoint.x,nextPoint.y return end
    end
    if u.cool>0 then return end
    u.cool=def.rate
    local dmg=def.dmg
    if target.kind=="wall" then dmg=dmg*(def.wallBonus or 1) end
    if B[target.kind].make or B[target.kind].kind=="store" then dmg=dmg*(def.resBonus or 1) end
    hit(target,dmg)
    local z=B[target.kind].size/2
    local center={x=target.x+z,y=target.y+z}
    fire(r,u,center)
    if def.splash then
        for _,b in ipairs(r.targets) do if b~=target and b.hp>0 and rect(center,b)<=def.splash then hit(b,def.dmg) end end
    end
    if def.wallBonus then u.hp=0 end
end
function Battle.step(s,r,dt)
    if not r.started then return false end
    r.time=math.max(0,r.time-dt)
    for _,u in ipairs(r.units) do if u.hp>0 then unitStep(r,u,dt) end end
    for _,b in ipairs(r.targets) do
        local d=B[b.kind]
        if b.hp>0 and d.kind=="defense" then
            b.cool=b.cool-dt
            if b.cool<=0 then
                local center={x=b.x+d.size/2,y=b.y+d.size/2}
                local u=nearby(r.units,center,d.range,function(v)
                    return ((U[v.kind].air and d.air) or (not U[v.kind].air and d.ground)) and distance(v,center)>=(d.minRange or 0)
                end)
                if u then
                    local damage=math.floor(d.dmg*1.17^(b.level-1)+.5)
                    hit(u,damage)
                    fire(r,center,u)
                    if d.splash then for _,v in ipairs(r.units) do if v~=u and v.hp>0 and distance(v,u)<=d.splash then hit(v,damage) end end end
                    b.cool=d.rate
                end
            end
        end
    end
    for _,cat in ipairs(r.cats) do
        if cat.hp>0 then
            local d=C.cats[cat.kind]
            local u,dist=nearby(r.units,cat,8,function(v) return not U[v.kind].air end)
            cat.cool=cat.cool-dt
            if u and dist>d.range then approach(cat,u.x,u.y,d.speed,dt)
            elseif u and cat.cool<=0 then hit(u,d.dmg) cat.cool=d.rate end
        end
    end
    local dead,total,hq=0,0,0
    for _,b in ipairs(r.targets) do
        if b.kind~="wall" then total=total+1 if b.hp<=0 then dead=dead+1 if b.kind=="hq" then hq=1 end end end
    end
    r.pct=dead/total
    r.stars=hq+(dead*2>=total and 1 or 0)+(dead==total and 1 or 0)
    if r.opponent then r.stars=math.floor(r.pct*5) end
    if r.time<=0 or dead==total then return true end
    if Rules.housing(s)>0 then return false end
    for _,u in ipairs(r.units) do if u.hp>0 then return false end end
    return true
end
function Battle.finish(s,r)
    local gained
    if r.opponent then
        if r.scouting or not r.started then return "กลับฐานแล้ว" end
        gained=r.stars
    else
        local k=tostring(r.stage)
        gained=math.max(0,r.stars-(s.best[k] or 0))
        s.best[k]=math.max(r.stars,s.best[k] or 0)
        if r.stars>0 then s.stage=math.min(60,math.max(s.stage,r.stage+1)) s.guideDone=true end
    end
    s.medals,s.gems=s.medals+gained,s.gems+gained
    local msg={}
    for _,res in ipairs({"honey","veggie","syrup"}) do
        local got=0
        for i,b in ipairs(r.targets) do got=got+(1-b.hp/b.max)*r.loot[i][res] end
        got=math.floor(got)
        s[res]=math.max(s[res],math.min(Rules.capacity(s,res),s[res]+got))
        msg[res]=got
    end
    return string.format("%s   ★ %d/%d   ทำลาย %d%%   น้ำผึ้ง +%d   cola +%d",r.opponent or ("ฐานแมว "..r.stage),r.stars,r.opponent and 5 or 3,math.floor(r.pct*100),msg.honey,msg.veggie)
end
return Battle
