local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local GuiService=game:GetService("GuiService")
-- This is a touch-driven strategy board, with no character movement.
GuiService.TouchControlsEnabled=false
local TweenService=game:GetService("TweenService")
local Rules=require(Rep:WaitForChild("Rules"))
local Sprites=require(Rep:WaitForChild("Sprites"))
local Premium=require(Rep:WaitForChild("Premium"))
local remote=Rep:WaitForChild("DuckCommand")
local gui=Instance.new("ScreenGui")
gui.Name="NovaDuck"
gui.ResetOnSpawn=false
gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
gui.Parent=Players.LocalPlayer:WaitForChild("PlayerGui")
local function rgb(r,g,b) return Color3.fromRGB(r,g,b) end
local dark=rgb(27,45,48)
local light=rgb(255,247,220)
local gold=rgb(255,201,83)
local clear=Color3.new(1,1,1)
local function box(parent,x,y,w,h,color,alpha)
    local f=Instance.new("Frame")
    f.Active=false
    f.BackgroundColor3=color
    f.BackgroundTransparency=alpha or 0
    f.BorderSizePixel=0
    f.Position=UDim2.fromOffset(x,y)
    f.Size=UDim2.fromOffset(w,h)
    f.Parent=parent
    return f
end
local function rounded(o,n)
    local c=Instance.new("UICorner")
    c.CornerRadius=UDim.new(0,n)
    c.Parent=o
end
local function text(parent,value,x,y,w,h,size,color)
    local t=Instance.new("TextLabel")
    t.BackgroundTransparency=1
    t.Position=UDim2.fromOffset(x,y)
    t.Size=UDim2.fromOffset(w,h)
    t.TextColor3=color
    t.Font=Enum.Font.GothamBold
    t.TextSize=size
    t.Text=value
    t.Parent=parent
    return t
end
local function button(parent,value,x,y,w,h,callback,color)
    local t=Instance.new("TextButton")
    t.BackgroundColor3=color or dark
    t.TextColor3=light
    t.Text=value
    t.Font=Enum.Font.GothamBold
    t.TextSize=15
    t.TextWrapped=true
    t.BorderSizePixel=0
    t.Position=UDim2.fromOffset(x,y)
    t.Size=UDim2.fromOffset(w,h)
    rounded(t,8)
    t.Active=true
    local touch,lastTouch
    local function finishTouch(input)
        if input and input~=lastTouch and t.Parent and t.Visible and t.Interactable then
            lastTouch=input
            touch=nil
            callback()
        end
    end
    t.InputBegan:Connect(function(input)
        if input.UserInputType==Enum.UserInputType.Touch then touch=input end
    end)
    t.TouchTap:Connect(function(positions)
        if #positions==1 then finishTouch(touch) end
    end)
    t.Activated:Connect(function(input)
        if input and input.UserInputType==Enum.UserInputType.Touch then
            finishTouch(input)
        else
            callback()
        end
    end)
    t.Parent=parent
    return t
end
-- The terrain extends under device insets. Interactive controls stay in the Roblox safe area.
local worldGui=Instance.new("ScreenGui")
worldGui.Name="NovaDuckMap"
worldGui.ResetOnSpawn=false
worldGui.DisplayOrder=10
worldGui.ScreenInsets=Enum.ScreenInsets.None
worldGui.ClipToDeviceSafeArea=false
worldGui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
worldGui.Parent=gui.Parent
gui.DisplayOrder=11
local viewport=box(worldGui,0,0,1,1,rgb(121,161,96))
viewport.Name="Map"
viewport.Size=UDim2.fromScale(1,1)
viewport.ClipsDescendants=true
local ground=box(viewport,0,0,1024,512,clear,1)
ground.Name="OriginalTerrain"
ground.AnchorPoint=Vector2.new(.5,.5)
Sprites.add(ground,"terrain")
local root=box(gui,0,0,1,1,clear,1)
root.Size=UDim2.fromScale(1,1)
local C=require(Rep.Catalog)
local B,U=C.buildings,C.units
local Input=game:GetService("UserInputService")
local green=rgb(48,127,69)
local orange=rgb(183,90,24)
local cream=rgb(255,247,220)
local labels={honey="น้ำผึ้ง",veggie="cola",syrup="ไซรัป",gems="เพชร"}
local state,raid,selection,ghost,menu,stage,pick,modal,category
local now,sequence,lastShot=0,0,0
local requests={}
local scale,focusX,focusY=1,20,20
local views={}
local lastBattlePacket=0
local controls=box(root,0,0,1,1,clear,1)
controls.Size=UDim2.fromScale(1,1)
local stats=text(root,"กำลังเปิดฐาน…",0,2,1,28,15,cream)
stats.TextStrokeTransparency=.3
local note=text(root,"",0,32,1,42,14,cream)
note.TextStrokeTransparency=.25
note.TextWrapped=true
local notice,noticeUntil="",0
local board=box(viewport,0,0,1,1,clear,1)
board.Size=UDim2.fromScale(1,1)
local touchLayer=box(viewport,0,0,1,1,clear,1)
touchLayer.Size=UDim2.fromScale(1,1)
touchLayer.Active=true
touchLayer.ZIndex=3
local draw,refresh,showMenu,refreshHud
local function info(message)
    notice=message or ""
    noticeUntil=os.clock()+3.5
    note.Text=notice
end
local function command(action,a,b,c,onSuccess)
    sequence=sequence+1
    if onSuccess then requests[sequence]=onSuccess end
    remote:FireServer(action,a,b,c,sequence)
end
local function unitScale()
    local v=viewport.AbsoluteSize
    return math.clamp(math.min(v.X/24,v.Y/13.2),15,72)*scale*.70710678
end
local function project(x,y)
    local v=viewport.AbsoluteSize
    local z=unitScale()
    return Vector2.new(v.X*.5+(x-y-focusX+focusY)*z,v.Y*.5+(x+y-focusX-focusY)*z*.75)
end
local function unproject(p)
    local v,o,z=viewport.AbsoluteSize,viewport.AbsolutePosition,unitScale()
    local a=(p.X-o.X-v.X*.5)/z
    local b=(p.Y-o.Y-v.Y*.5)/(z*.75)
    return focusX+(a+b)*.5,focusY+(b-a)*.5
end
local function closeMenu()
    if modal then modal:Destroy() modal=nil end
    menu=nil
end
local function startGhost(k,i)
    closeMenu()
    local b=i and state.buildings[i]
    local x,y
    if b then x,y=b.x,b.y else x,y=Rules.nearest(state,k,math.floor(focusX),math.floor(focusY)) end
    if not x then info("พื้นที่ฐานเต็ม") return end
    selection=nil
    ghost={kind=k,x=x,y=y,index=i}
    refresh()
end
local function setGhost(x,y)
    local z=B[ghost.kind].size
    ghost.x=math.clamp(math.floor(x-z*.5+.5),0,39)
    ghost.y=math.clamp(math.floor(y-z*.5+.5),0,39)
    draw()
end
local function mainButton(title,f,color)
    local b=button(controls,title,0,0,1,44,f,color or green)
    return b
end
local function layoutButtons()
    local list={}
    for _,child in ipairs(controls:GetChildren()) do if child:IsA("GuiButton") then table.insert(list,child) end end
    local v=root.AbsoluteSize
    local gap=5
    local w=math.min(146,(v.X-12-gap*(#list-1))/math.max(1,#list))
    for i,b in ipairs(list) do
        local x=6+(i-1)*(w+gap)
        if i==#list and #list>1 then x=v.X-w-6 end
        b.Position=UDim2.fromOffset(x,math.max(0,v.Y-49))
        b.Size=UDim2.fromOffset(w,44)
        b.TextSize=math.clamp(math.floor(w/7.5),11,16)
    end
end
refreshHud=function()
    local w=root.AbsoluteSize.X
    stats.Size=UDim2.fromOffset(w,28)
    note.Size=UDim2.fromOffset(w,42)
    if not state then return end
    if raid then
        stats.Text=string.format("%s    ★ %d/%d    %d%%    %d:%02d",raid.opponent or ("ฐานแมว "..raid.stage),raid.stars,raid.opponent and 5 or 3,math.floor(raid.pct*100),math.floor(raid.time/60),math.floor(raid.time%60))
    else
        stats.Text=string.format("น้ำผึ้ง %d   •   cola %d   •   ไซรัป %d   •   💎 %d",math.floor(state.honey),math.floor(state.veggie),math.floor(state.syrup),state.gems)
    end
    if os.clock()<noticeUntil then note.Text=notice
    elseif ghost then note.Text="ลากรูปอาคารหรือแตะพื้นเพื่อเลือกตำแหน่ง แล้วกดยืนยันวาง"
    elseif raid and raid.scouting then note.Text="สำรวจฐานก่อนตัดสินใจบุก"
    elseif raid then note.Text=(pick and U[pick].name or "เลือกเป็ด").."  •  แตะพื้นที่นอกฐานเพื่อปล่อยทีละตัว"
    elseif selection then
        local b=state.buildings[selection]
        note.Text=b and (B[b.kind].name.."  Lv."..b.level..(b.finish and ("  ⏳ "..math.max(0,b.finish-now).." วิ") or "")) or ""
    else note.Text=Rules.lesson(state) or "" end
end
local function visibleUnits()
    local keys={}
    for _,k in ipairs(C.unitOrder) do if (state.army[k] or 0)>0 then table.insert(keys,k) end end
    return keys
end
local function rebuildButtons()
    controls:ClearAllChildren()
    if not state or modal then return end
    if ghost then
        mainButton("ยกเลิก",function() ghost=nil refresh() end)
        mainButton("ยืนยันวาง",function()
            local g=ghost
            if not Rules.site(state,g.kind,g.x,g.y,g.index) then info("สีแดง วางทับอาคารหรือขอบแผนที่ไม่ได้") return end
            command(g.index and "move" or "build",g.index or g.kind,g.x,g.y,function(ok)
                if ok then
                    if g.kind=="wall" and not g.index and Rules.count(state,"wall")<Rules.limit(state,"wall") then
                        local x,y=Rules.nearest(state,"wall",g.x+1,g.y)
                        if x then g.x,g.y=x,y else ghost=nil end
                    else ghost=nil end
                    refresh()
                end
            end)
        end,orange)
    elseif raid and raid.scouting then
        mainButton("กลับฐาน",function() command("retreat") end)
        mainButton("ค้นหาถัดไป",function() command("scout") end)
        mainButton("เริ่มบุก",function() command("attackPlayer") end,orange)
    elseif raid then
        mainButton("ถอนกองทัพ",function() showMenu("retreat") end,orange)
        local strip=Instance.new("ScrollingFrame")
        strip.Name="TroopBar"
        strip.BackgroundTransparency=1
        strip.BorderSizePixel=0
        strip.ScrollingDirection=Enum.ScrollingDirection.X
        strip.ScrollBarThickness=3
        strip.Position=UDim2.new(0,math.min(154,root.AbsoluteSize.X*.29),1,-59)
        strip.Size=UDim2.new(1,-math.min(160,root.AbsoluteSize.X*.30),0,58)
        strip.Parent=controls
        local cards=visibleUnits()
        for i,k in ipairs(cards) do
            local b=button(strip,"",(i-1)*74,0,70,51,function() pick=k refresh() end,k==pick and orange or green)
            local icon=box(b,2,0,40,39,clear,1)
            Sprites.troop(icon,k)
            text(b,"×"..state.army[k],39,1,29,22,13,cream)
            text(b,U[k].name,1,34,68,15,10,cream)
        end
        strip.CanvasSize=UDim2.fromOffset(#cards*74,0)
    elseif selection then
        local b=state.buildings[selection]
        mainButton("กลับ",function() selection=nil refresh() end)
        mainButton("ย้าย",function() startGhost(b.kind,selection) end)
        if b.kind=="barracks" or b.kind=="camp" then mainButton("ฝึกเป็ด",function() showMenu("army") end) end
        if not b.finish and b.level<B[b.kind].levelCaps[state.buildings[1].level] then
            local r,n=Rules.price(state,b.kind,b.level+1)
            mainButton("อัปเกรด "..n.." "..labels[r],function() command("upgrade",selection) end,orange)
        end
    else
        mainButton("สร้าง",function() category="defense" showMenu("build") end)
        mainButton("กองทัพ",function() showMenu("army") end)
        mainButton("ฐานพิเศษ",function() showMenu("premium") end)
        mainButton("บุก!",function() stage=state.stage showMenu("raid") end,orange)
    end
    layoutButtons()
end
showMenu=function(which)
    local scrollPosition=modal and modal:FindFirstChild("List") and modal.List.CanvasPosition or Vector2.zero
    local old=menu
    closeMenu()
    menu=which
    controls:ClearAllChildren()
    local v=root.AbsoluteSize
    local w,h=math.min(520,v.X-12),math.min(410,v.Y-10)
    modal=box(root,(v.X-w)/2,(v.Y-h)/2,w,h,rgb(44,62,47))
    modal.Active=true rounded(modal,12)
    local titles={build="สร้างอาคาร",army="ลานฝึกเป็ด",raid="เลือกฐานแมว",deploy="เลือกกองเป็ด",retreat="ถอนกองทัพ",premium="ฐานพิเศษ Lv.9",help="วิธีเล่น",result="ผลการบุก"}
    text(modal,titles[which],6,4,w-62,32,19,cream)
    button(modal,"ปิด",w-56,4,50,32,function() closeMenu() refresh() end)
    local y=42
    if which=="build" then
        local cats={{"defense","ป้องกัน"},{"resource","ทรัพยากร"},{"army","กองทัพ"}}
        for i,p in ipairs(cats) do
            button(modal,p[2],6+(i-1)*(w-12)/3,40,(w-20)/3,33,function() category=p[1] showMenu("build") end,category==p[1] and orange or green)
        end
        y=78
    end
    local list=Instance.new("ScrollingFrame")
    list.Name="List"
    list.BackgroundTransparency=1 list.BorderSizePixel=0 list.ScrollBarThickness=5
    list.Position=UDim2.fromOffset(6,y) list.Size=UDim2.fromOffset(w-12,h-y-6) list.Parent=modal
    local line=0
    local function row(title,fn,enabled,k)
        local b=button(list,title,k and 49 or 2,line,k and w-74 or w-25,41,fn,enabled==false and rgb(94,95,85) or green)
        b.TextSize=14
        if k then
            local icon=box(list,2,line,42,40,clear,1)
            if B[k] then Sprites.building(icon,k,1) else Sprites.troop(icon,k) end
        end
        line=line+46
    end
    if which=="build" then
        for _,k in ipairs(C.order) do
            local d=B[k]
            local section=(d.kind=="defense" or d.wall) and "defense" or (d.make or d.kind=="store") and "resource" or "army"
            if k~="hq" and section==category then
                local n,limit=Rules.count(state,k),Rules.limit(state,k)
                local r,price=Rules.price(state,k,1)
                local reason=limit==0 and ("เปิดที่บ้าน Lv."..(d.unlock or 2)) or n>=limit and "สร้างครบแล้ว" or nil
                local title=d.name.."   "..(reason or ((price or 0).." "..labels[r].."   "..n.."/"..limit))
                row(title,function() if reason then info(reason) else startGhost(k) end end,not reason,k)
            end
        end
    elseif which=="army" then
        local used,limit,level=Rules.housing(state)
        text(list,"ที่พัก "..used.."/"..limit.."    cola "..math.floor(state.veggie),2,0,w-28,28,15,cream)
        line=30
        if state.trained and not state.guideDone then
            row("พาเป็ดไปบุก",function() command("raid",1) end)
        end
        for _,k in ipairs(C.unitOrder) do
            local u=U[k]
            local open=(u.unlock or 1)<=level
            row(u.name.." ×"..(state.army[k] or 0).."    "..(open and ("ฝึก "..u.cost.." "..labels[u.res]) or ("ลานฝึก Lv."..u.unlock)),function()
                if open then command("train",k,nil,nil,function() if menu=="army" then showMenu("army") end end) end
            end,open,k)
        end
    elseif which=="raid" then
        row("ค้นหาฐานผู้เล่น",function() closeMenu() info("กำลังค้นหาฐานผู้เล่น…") command("scout") refresh() end)
        for n=1,math.min(60,state.stage+2) do
            local unlocked=n<=state.stage
            row("ฐานแมว "..n.."    "..(unlocked and ("★ "..(state.best[tostring(n)] or 0).."/3    สำรวจฐาน") or "ยังไม่เปิด"),function()
                if unlocked then command("raid",n,nil,nil,function(ok) if ok then closeMenu() refresh() end end) end
            end,unlocked)
        end
    elseif which=="result" then
        local t=text(list,notice,6,5,w-35,92,18,cream)
        t.TextWrapped=true
        line=110
        row("กลับฐาน",function() closeMenu() refresh() end)
    elseif which=="deploy" then
        for _,k in ipairs(visibleUnits()) do row(U[k].name.." ×"..state.army[k],function() pick=k closeMenu() refresh() end) end
    elseif which=="retreat" then
        row("กลับฐานพร้อมเป็ดที่ยังไม่ได้ปล่อย",function() command("retreat") closeMenu() refresh() end)
    elseif which=="premium" then
        local a=box(list,0,0,(w-24)/2,h-130,clear,1)
        local b=box(list,(w-24)/2,0,(w-24)/2,h-130,clear,1)
        Premium.draw(a,"premiumHQ") Premium.draw(b,"commander") line=h-118
    elseif which=="help" then
        row("เริ่มคำแนะนำในฐาน",function() command("replayGuide") closeMenu() refresh() end)
        row("ข้ามคำแนะนำ",function() command("skipGuide") closeMenu() refresh() end)
    end
    list.CanvasSize=UDim2.fromOffset(0,line)
    if old==which then list.CanvasPosition=scrollPosition end
end
local help=button(root,"?",0,0,30,30,function() if state and not raid then showMenu("help") end end)
help.Position=UDim2.new(1,-32,0,0)
local active={}
local function object(id,k,lv,isUnit,isCat)
    active[id]=true
    local item=views[id]
    if item and (item.kind~=k or item.level~=lv) then item.frame:Destroy() item=nil end
    if not item then
        local f=box(board,0,0,1,1,clear,1)
        f.AnchorPoint=Vector2.new(.5,.75)
        local picture
        if isUnit then picture=Sprites.troop(f,k)
        else picture=Sprites.building(f,k,lv) end
        local bar=box(f,0,0,1,3,dark)
        bar.AnchorPoint=Vector2.new(.5,1)
        bar.Position=UDim2.fromScale(.5,1)
        bar.Size=UDim2.fromScale(.68,.05)
        local fill=box(bar,0,0,1,1,green)
        item={frame=f,bar=bar,fill=fill,kind=k,level=lv,picture=picture}
        views[id]=item
    end
    return item
end
local function place(id,b,isUnit,isCat)
    local z=unitScale()
    local size=(not isUnit and B[b.kind].size) or 0
    local p=project(b.x+size/2,b.y+size/2)
    local item=object(id,b.kind,b.level or 1,isUnit,isCat)
    local f=item.frame
    f.Visible=(not b.hp or b.hp>0) and p.X>=-200 and p.X<=viewport.AbsoluteSize.X+200 and p.Y>=-200 and p.Y<=viewport.AbsoluteSize.Y+200
    if not f.Visible then return end
    if isUnit then
        local dx,dy=b.x-(item.lastX or b.x),b.y-(item.lastY or b.y)
        if math.abs(dx)+math.abs(dy)>.01 then item.dir=math.floor(math.atan2(dy,dx)/(math.pi/4)+.5)%8 end
        item.lastX,item.lastY=b.x,b.y
        local phase=math.floor(os.clock()*5)%2
        Sprites.pose(item.picture,b.kind,item.dir or 2,phase+((b.cool or 0)>.32 and 2 or 0))
    end
    local span=isUnit and (isCat and 2.6 or math.max(2.3,(U[b.kind] and U[b.kind].h or 1)*2.4)) or size*(b.kind=="wall" and 2 or 2.55)
    f.Size=UDim2.fromOffset(z*span,z*span)
    local dest=UDim2.fromOffset(p.X,p.Y)
    if item.tween then item.tween:Cancel() item.tween=nil end
    if isUnit and item.previousPacket and item.previousPacket~=lastBattlePacket and (f.AbsolutePosition.X~=0 or f.AbsolutePosition.Y~=0) then
        item.tween=TweenService:Create(f,TweenInfo.new(.25,Enum.EasingStyle.Linear),{Position=dest})
        item.tween:Play()
    else f.Position=dest end
    item.previousPacket=lastBattlePacket
    f.ZIndex=2+math.floor((b.x+b.y+size)*8)
    item.bar.Visible=(b.hp and b.hp<b.max) or b.finish~=nil
    item.fill.BackgroundColor3=b.finish and gold or green
    item.fill.Size=UDim2.fromScale(b.hp and b.hp/b.max or b.finish and math.clamp(1-(b.finish-now)/math.max(1,B[b.kind].times[b.level+1]),.05,1) or 1,1)
end
local edges={}
for i=1,4 do
    edges[i]=box(board,0,0,1,3,green)
    edges[i].AnchorPoint=Vector2.new(.5,.5)
    edges[i].ZIndex=1000
end
local demoStart,demoIndex,demoDone
local demoPebble=box(board,0,0,7,7,gold)
demoPebble.Visible=false
demoPebble.ZIndex=1001
rounded(demoPebble,4)
local landing=text(board,"👇 แตะค้างเพื่อปล่อยเป็ด",0,0,145,29,14,cream)
landing.AnchorPoint=Vector2.new(.5,1)
landing.TextStrokeTransparency=.2
landing.ZIndex=1003
local wallLinks={}
local function connectWalls(buildings)
    local walls,visible={},{}
    for _,b in ipairs(buildings) do
        if b.kind=="wall" and (not b.hp or b.hp>0) then walls[b.x+40*b.y]=b end
    end
    for n,b in pairs(walls) do
        for axis,delta in ipairs({1,40}) do
            if walls[n+delta] then
                local key=n*2+axis
                visible[key]=true
                local f=wallLinks[key]
                if not f then
                    f=box(board,0,0,1,1,clear,1)
                    f.AnchorPoint=Vector2.new(.5,.6)
                    Sprites.wall(f,b.level,axis)
                    wallLinks[key]=f
                end
                local p=project(b.x+.5+(axis==1 and .5 or 0),b.y+.5+(axis==2 and .5 or 0))
                f.Position=UDim2.fromOffset(p.X,p.Y)
                f.Size=UDim2.fromOffset(unitScale()*1.8,unitScale()*1.8)
                f.ZIndex=2+math.floor((b.x+b.y+1.3)*8)
            end
        end
    end
    for key,f in pairs(wallLinks) do if not visible[key] then f:Destroy() wallLinks[key]=nil end end
end
draw=function()
    if not state then return end
    active={}
    local z=unitScale()
    local mid=project(20,20)
    ground.Position=UDim2.fromOffset(mid.X,mid.Y)
    ground.Size=UDim2.fromOffset(z*86,z*65)
    ground:FindFirstChildOfClass("ImageLabel").ScaleType=Enum.ScaleType.Stretch
    local buildings=raid and raid.targets or state.buildings
    connectWalls(buildings)
    demoPebble.Visible=false
    if not raid and not state.guideDone and not state.trained and not demoDone then
        for i,b in ipairs(buildings) do
            if b.kind=="slingshot" then
                if b.finish then demoIndex=i
                elseif demoIndex==i then
                    demoStart=demoStart or os.clock()
                    local age=os.clock()-demoStart
                    if age<3 then
                        note.Text="ดูหนังสติ๊กยักษ์ยิงแมวที่เข้ามาใกล้ฐาน"
                        local cat={kind="cat_spatula",x=b.x+4.5-math.min(1,age),y=b.y-1.5,hp=1,max=1}
                        if age<1.65 then place("guide-cat",cat,true,true) end
                        if age>=.8 and age<=1.65 then
                            local pos=project(b.x+1,b.y+1):Lerp(project(cat.x,cat.y),math.clamp((age-.8)/.85,0,1))
                            demoPebble.Position=UDim2.fromOffset(pos.X,pos.Y)
                            demoPebble.Visible=true
                        end
                    else demoDone=true end
                end
                break
            end
        end
    end
    landing.Visible=raid and not raid.opponent and raid.stage==1 and not raid.started and not state.guideDone or false
    if landing.Visible then
        local point=project(21,12)
        landing.Position=UDim2.fromOffset(point.X,point.Y)
    end
    for i,b in ipairs(buildings) do
        if not ghost or i~=ghost.index then place("b"..i,b,false,false) end
    end
    if raid then
        for i,u in ipairs(raid.units) do place("u"..i,u,true,false) end
        for i,u in ipairs(raid.cats) do place("c"..i,u,true,true) end
    end
    if ghost then place("ghost",{kind=ghost.kind,x=ghost.x,y=ghost.y,level=ghost.index and state.buildings[ghost.index].level or 1},false,false) end
    for id,item in pairs(views) do if not active[id] then item.frame:Destroy() views[id]=nil end end
    local b=ghost or (selection and not raid and state.buildings[selection])
    for _,edge in ipairs(edges) do edge.Visible=b~=nil end
    if b then
        local x,y,size=b.x,b.y,B[b.kind].size
        local points={project(x,y),project(x+size,y),project(x+size,y+size),project(x,y+size)}
        for i,line in ipairs(edges) do
            local a,t=points[i],points[i%4+1]
            line.Position=UDim2.fromOffset((a.X+t.X)/2,(a.Y+t.Y)/2)
            line.Size=UDim2.fromOffset((t-a).Magnitude,4)
            line.Rotation=math.deg(math.atan2(t.Y-a.Y,t.X-a.X))
            line.BackgroundColor3=ghost and (Rules.site(state,b.kind,x,y,b.index) and rgb(86,255,121) or rgb(254,79,67)) or gold
        end
    end
end
refresh=function() refreshHud() rebuildButtons() draw() end
local function tap(p)
    if not state or modal then return end
    local x,y=unproject(p)
    if ghost then setGhost(x,y) return end
    if raid then
        if raid.scouting then return end
        if not pick then showMenu("deploy") else command("deploy",pick,x,y) end
        return
    end
    selection=nil
    local top=-1
    for i,b in ipairs(state.buildings) do
        local size=B[b.kind].size
        local f=views["b"..i]
        local origin=f and f.frame.AbsolutePosition
        local dim=f and f.frame.AbsoluteSize
        local over=origin and p.X>=origin.X+dim.X*.17 and p.X<=origin.X+dim.X*.83 and p.Y>=origin.Y+dim.Y*.16 and p.Y<=origin.Y+dim.Y*.83
        if (over or (x>=b.x and x<=b.x+size and y>=b.y and y<=b.y+size)) and b.x+b.y>=top then selection=i top=b.x+b.y end
    end
    refresh()
end
local touches={}
local function pos(input) return Vector2.new(input.Position.X,input.Position.Y) end
local function pairPoints()
    local first
    for _,g in pairs(touches) do if first then return first,g end first=g end
end
touchLayer.InputBegan:Connect(function(input)
    local t=input.UserInputType
    if modal or not state or (t~=Enum.UserInputType.Touch and t~=Enum.UserInputType.MouseButton1) then return end
    local p=pos(input)
    local x,y=unproject(p)
    local hold=ghost and math.abs(x-ghost.x-B[ghost.kind].size/2)<2 and math.abs(y-ghost.y-B[ghost.kind].size/2)<2
    touches[input]={p=p,start=p,dragGhost=hold}
    local a,b=pairPoints()
    if b then a.moved=true b.moved=true end
    if raid and not raid.scouting and pick then
        local g=touches[input]
        task.delay(.4,function()
            while touches[input]==g and not g.moved and raid and not modal and pick do
                g.repeating=true
                local wx,wy=unproject(g.p)
                command("deploy",pick,wx,wy)
                task.wait(.22)
            end
        end)
    end
end)
Input.InputChanged:Connect(function(input)
    local g=touches[input]
    if input.UserInputType==Enum.UserInputType.MouseWheel and not modal then scale=math.clamp(scale*1.15^input.Position.Z,.45,2.8) draw() return end
    if input.UserInputType==Enum.UserInputType.MouseMovement then for key,v in pairs(touches) do if key.UserInputType==Enum.UserInputType.MouseButton1 then g=v break end end end
    if not g then return end
    local a,b=pairPoints()
    local p=pos(input)
    if b then
        local length=(a.p-b.p).Magnitude
        local mid=(a.p+b.p)/2
        local wx,wy=unproject(mid)
        g.p=p
        scale=math.clamp(scale*(a.p-b.p).Magnitude/math.max(1,length),.45,2.8)
        local nx,ny=unproject((a.p+b.p)/2)
        focusX=math.clamp(focusX+wx-nx,1,39) focusY=math.clamp(focusY+wy-ny,1,39)
    else
        if not g.moved and (p-g.start).Magnitude<7 then return end
        g.moved=true
        if g.dragGhost and ghost then setGhost(unproject(p))
        else
            local ox,oy=unproject(g.p) local nx,ny=unproject(p)
            focusX=math.clamp(focusX+ox-nx,1,39) focusY=math.clamp(focusY+oy-ny,1,39)
        end
        g.p=p
    end
    draw()
end)
Input.InputEnded:Connect(function(input)
    local g=touches[input]
    if g then touches[input]=nil if not g.repeating and not g.moved and (pos(input)-g.start).Magnitude<9 then tap(pos(input)) end end
end)
local function actionsKey()
    if raid then return "r"..tostring(raid.scouting)..(pick or "")..tostring(state.army[pick or ""] or 0) end
    local b=selection and state.buildings[selection]
    return b and ("b"..selection.."-"..b.level.."-"..tostring(b.finish)) or "home"
end
remote.OnClientEvent:Connect(function(base,battle,message,t,ack,ok)
    local previous=state and actionsKey()
    local changedMode=(not raid)~=(not battle)
    state,raid,now=base,battle or nil,t
    if raid then lastBattlePacket=lastBattlePacket+1 end
    if changedMode then closeMenu() selection=nil ghost=nil focusX,focusY,scale=20,20,1 lastShot=0 end
    if raid and (not pick or (state.army[pick] or 0)<1) then pick=visibleUnits()[1] end
    if message and message~="" then
        info(message)
        if changedMode and not raid and string.find(message,"★",1,true) then showMenu("result") end
    end
    if ack and requests[ack] then local fn=requests[ack] requests[ack]=nil fn(ok) end
    if changedMode or previous~=actionsKey() then rebuildButtons() end
    refreshHud() draw()
    if raid then
        for _,s in ipairs(raid.shots) do
            if s.id>lastShot then
                lastShot=s.id
                local a,b=project(s.x,s.y),project(s.tx,s.ty)
                local f=box(board,a.X,a.Y,5,5,gold)
                f.ZIndex=1002 rounded(f,3)
                TweenService:Create(f,TweenInfo.new(.14),{Position=UDim2.fromOffset(b.X,b.Y)}):Play()
                task.delay(.16,function() f:Destroy() end)
            end
        end
    end
end)
task.spawn(function()
    while gui.Parent do
        task.wait(.08)
        if demoStart and not demoDone and not raid and not state.guideDone and not state.trained then draw() end
    end
end)
root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
    if modal then showMenu(menu) else layoutButtons() end
    refreshHud() draw()
end)
task.spawn(function()
    repeat command("sync") task.wait(2) until state
end)
