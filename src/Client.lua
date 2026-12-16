local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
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
    t.Activated:Connect(callback)
    t.Parent=parent
    return t
end
local root=box(gui,0,0,1,1,rgb(127,166,109))
root.Size=UDim2.fromScale(1,1)
local gradient=Instance.new("UIGradient")
gradient.Color=ColorSequence.new(rgb(149,186,147),rgb(206,214,147))
gradient.Rotation=85
gradient.Parent=root
local header=box(root,0,0,1,66,dark)
header.Size=UDim2.new(1,0,0,66)
local title=text(header,"NOVA DUCK",0,1,1,30,20,gold)
title.Size=UDim2.new(1,0,0,30)
local portrait=box(header,8,6,50,50,clear,1)
Sprites.add(portrait,"colonel")
local wallet=text(header,"กำลังเปิดฐาน…",0,30,1,32,15,light)
wallet.Size=UDim2.new(1,0,0,32)
local viewport=box(root,0,0,1,1,rgb(105,149,84))
viewport.ClipsDescendants=true
local field=box(viewport,0,0,690,425,clear,1)
field.AnchorPoint=Vector2.new(0.5,0.5)
local fieldScale=Instance.new("UIScale")
fieldScale.Parent=field
local function iso(x,y) return 345+(x-y)*50,48+(x+y-2)*29 end
local state,raid,serverTime
local preview=false
local showNames={premiumHQ="บ้านผู้พันทองคำ",lookout="หอยิงไกล",flame="ป้อมพ่นไฟ"}
local premiumLayout={}
for _,item in ipairs({
    {"premiumHQ",3,3},{"camp",5,4},{"tower",1,3},{"tower",5,1},{"flame",3,1},
    {"flame",6,5},{"lookout",2,5},{"tank",4,1},{"tank",5,2},{"tank",6,2},
    {"pump",1,4},{"pump",1,5},{"pump",2,6},{"pump",3,6}
}) do table.insert(premiumLayout,{kind=item[1],x=item[2],y=item[3],level=9}) end
local selected,placing,moving=nil,nil,false
local menu=false
local resultMessage
local primary=rgb(31,109,75)
local latestNotice,noticeUntil="",0
local tileControls={}
local scene=box(field,0,0,690,425,clear,1)
scene.ZIndex=2
local buildingViews={}
local troops={}
local function tileClick(x,y)
    if raid or preview then return end
    if placing then remote:FireServer("build",placing,x,y)
    elseif moving then remote:FireServer("move",selected,x,y) end
end
for x=1,Rules.grid do
    for y=1,Rules.grid do
        local px,py=iso(x,y)
        local f=box(field,px-51,py+12,102,58,clear,1)
        Sprites.add(f,"tile")
        local b=button(f,"",25,11,52,33,function() tileClick(x,y) end)
        b.BackgroundTransparency=1
        b.ZIndex=2
        table.insert(tileControls,{button=b,x=x,y=y})
    end
end
local hud=box(root,0,0,1,116,dark)
hud.AnchorPoint=Vector2.new(0.5,1)
hud.Position=UDim2.fromScale(0.5,1)
local note=text(hud,"",6,2,1,28,14,light)
note.Size=UDim2.new(1,-12,0,28)
note.TextWrapped=true
local row=box(hud,4,33,1,76,clear,1)
row.Size=UDim2.new(1,-8,0,76)
local rowLayout=Instance.new("UIGridLayout")
rowLayout.FillDirection=Enum.FillDirection.Horizontal
rowLayout.HorizontalAlignment=Enum.HorizontalAlignment.Center
rowLayout.VerticalAlignment=Enum.VerticalAlignment.Center
rowLayout.CellPadding=UDim2.fromOffset(4,4)
rowLayout.Parent=row
local actions={}
local function layout()
    local size=root.AbsoluteSize
    if size.X<1 or size.Y<1 then return end
    local side=size.X>=520 and size.X>size.Y*1.35
    local headerH=side and 44 or 56
    header.Size=UDim2.new(1,0,0,headerH)
    title.Position=UDim2.fromOffset(0,0)
    title.Size=UDim2.new(1,0,0,headerH*.53)
    wallet.Position=UDim2.fromOffset(0,headerH*.53)
    wallet.Size=UDim2.new(1,0,0,headerH*.46)
    title.TextSize=side and 16 or 18
    wallet.TextSize=side and 12 or 14
    portrait.Size=UDim2.fromOffset(headerH-6,headerH-6)
    portrait.Position=UDim2.fromOffset(6,3)
    portrait.Visible=size.X>=350
    local panelW=side and math.clamp(math.floor(size.X*.33),175,275) or size.X
    local columns=side and 1 or math.min(2,math.max(1,#actions))
    local lines=math.ceil(#actions/columns)
    local panelH=side and size.Y-headerH or (52+lines*46)
    local mapW=side and size.X-panelW or size.X
    local mapH=size.Y-headerH-(side and 0 or panelH)
    hud.AnchorPoint=Vector2.zero
    hud.Position=UDim2.fromOffset(side and mapW or 0,side and headerH or size.Y-panelH)
    hud.Size=UDim2.fromOffset(panelW,panelH)
    viewport.Position=UDim2.fromOffset(0,headerH)
    viewport.Size=UDim2.fromOffset(mapW,math.max(1,mapH))
    local noteH=side and math.clamp(math.floor(panelH*.30),44,84) or 48
    note.Size=UDim2.new(1,-16,0,noteH)
    note.Position=UDim2.fromOffset(8,1)
    note.TextSize=side and 17 or 16
    row.Position=UDim2.fromOffset(7,noteH+2)
    row.Size=UDim2.new(1,-14,0,math.max(1,panelH-noteH-5))
    rowLayout.FillDirectionMaxCells=columns
    rowLayout.CellSize=UDim2.fromOffset(math.floor((panelW-14-(columns-1)*4)/columns),
        math.max(20,math.min(48,math.floor((panelH-noteH-7-math.max(0,lines-1)*4)/math.max(1,lines)))))
    -- Frame the buildings closely. When placing or touring, show every square.
    local left,right,top,bottom=43,647,42,410
    if state and not (placing or moving or preview) then
        left,right,top,bottom=1000,-1000,1000,-1000
        local list=raid and raid.targets or state.buildings
        for _,item in ipairs(list) do
            local x,y=iso(item.x,item.y)
            left=math.min(left,x-62) right=math.max(right,x+62)
            top=math.min(top,y-78) bottom=math.max(bottom,y+62)
        end
        if raid then bottom=math.max(bottom,404) end
    end
    local scale=math.max(.1,math.min((mapW-8)/(right-left),(mapH-6)/(bottom-top),2.3))
    fieldScale.Scale=scale
    field.AnchorPoint=Vector2.zero
    field.Position=UDim2.fromOffset((mapW-(left+right)*scale)/2,(mapH-(top+bottom)*scale)/2)
end
root:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
local function clearActions()
    for _,b in ipairs(actions) do b:Destroy() end
    actions={}
end
local function action(label,fn,c)
    local b=button(row,label,0,0,110,44,fn,c)
    b.LayoutOrder=#actions+1
    table.insert(actions,b)
end
rowLayout.SortOrder=Enum.SortOrder.LayoutOrder
local redraw
local function choose(value)
    menu=false
    selected=value
    placing=nil
    moving=false
    redraw()
end
local function pickSite(kind)
    selected=nil
    placing=kind
    moving=false
    redraw()
end
local function renderActions()
    clearActions()
    local lesson=Rules.lesson(state)
    if resultMessage then
        action("กลับไปดูฐาน",function() resultMessage=nil choose(nil) end,primary)
    elseif preview then
        action("กลับฐานของฉัน",function() preview=false choose(nil) end)
    elseif raid then
        action("ถอนกองทัพ",function() remote:FireServer("retreat") end)
    elseif lesson then
        if lesson=="well" then
            action("สร้างบ่อน้ำผึ้งฟรี",function() remote:FireServer("guideWell") end,primary)
        else
            action("ส่งกองเป็ดบุก",function() remote:FireServer("raid") end,primary)
        end
        action("ข้ามการสอน",function() remote:FireServer("skipGuide") end)
    elseif placing or moving then
        action("ยกเลิก",function() choose(nil) end)
    elseif selected then
        local b=state.buildings[selected]
        local price=Rules.upgradePrice(b)
        if price then action("อัป "..price.." น้ำผึ้ง",function() remote:FireServer("upgrade",selected) end,primary) end
        action("ย้าย",function() moving=true redraw() end)
        if b.kind=="camp" and Rules.troopPrice(state) then
            action("อัปทหาร "..Rules.troopPrice(state).." เพชร",function() remote:FireServer("troop") end)
        end
        action("กลับ",function() choose(nil) end)
    elseif menu then
        for _,kind in ipairs({"pump","tank","tower"}) do
            if Rules.count(state,kind)<Rules.limit(state,kind) then
                local price=Rules.buildPrice(state,kind)
                action(Rules.names[kind].." "..(price==0 and "ฟรี" or price.." น้ำผึ้ง"),function() menu=false pickSite(kind) end)
            end
        end
        action("ชมฐาน Lv.9",function() preview=true choose(nil) end)
        action("กลับ",function() choose(nil) end)
    else
        action("บุกฐานแมว",function() remote:FireServer("raid") end,primary)
        action("สร้าง / ชมฐาน",function() menu=true redraw() end)
    end
    layout()
end
local function spriteAt(key,x,y,w,h,z)
    local f=box(scene,x,y,w,h,clear,1)
    f.ZIndex=z
    if key=="premiumHQ" or key=="uniform" then Premium.draw(f,key) else Sprites.add(f,key) end
    return f
end
-- Project the raised perimeter onto the same tile axes as the building footprints.
local function wall(x1,y1,x2,y2)
    local ax,ay=iso(x1,y1)
    local bx,by=iso(x2,y2)
    local dx,dy=bx-ax,by-ay
    local length=math.sqrt(dx*dx+dy*dy)
    local depth=math.clamp(9+math.floor((x1+y1+x2+y2)/2),2,31)
    for i,color in ipairs({rgb(82,89,91),rgb(174,174,161)}) do
        local f=box(scene,(ax+bx)/2,(ay+by)/2+36-i*4,length+3,8,color)
        f.AnchorPoint=Vector2.new(.5,.5)
        f.Rotation=math.deg(math.atan2(dy,dx))
        f.ZIndex=depth
    end
    local post=box(scene,ax-3,ay+23,7,12,rgb(202,183,126))
    post.ZIndex=depth+1
end
local function perimeter()
    for i=1,6 do
        local a=i-.45
        wall(.55,a,.55,a+1)
        wall(a,.55,a+1,.55)
        if i~=4 then wall(6.55,a,6.55,a+1) end
        wall(a,6.55,a+1,6.55)
    end
end
local function rebuild()
    scene:ClearAllChildren()
    buildingViews={}
    troops={}
    if preview then perimeter() end
    local list=preview and premiumLayout or (raid and raid.targets or state.buildings)
    for i,b in ipairs(list) do
        local px,py=iso(b.x,b.y)
        local w=b.kind=="premiumHQ" and 146 or (b.kind=="hq" and 113 or 86)
        local h=b.kind=="premiumHQ" and 142 or (b.kind=="hq" and 112 or 86)
        local f=spriteAt(b.kind,px-w/2,py+43-h,w,h,10+b.x+b.y)
        local tag=text(f,"",-8,h-5,w+16,18,13,light)
        tag.Visible=preview or (raid and true) or selected==i
        tag.BackgroundTransparency=.18
        tag.BackgroundColor3=dark
        rounded(tag,5)
        tag.ZIndex=3
        local hp
        if raid then
            local track=box(f,8,h+12,w-16,4,rgb(72,46,42))
            track.ZIndex=3
            hp=box(track,0,0,w-16,4,rgb(251,190,81))
            if b.kind=="hq" then
                local egg=box(f,w*.5-8,0,17,24,gold)
                rounded(egg,12)
                egg.ZIndex=3
            end
        end
        local hit=button(f,"",0,0,w,h,function()
            if raid then remote:FireServer("focus",i)
            elseif not placing and not moving and not Rules.lesson(state) and not resultMessage then choose(i) end
        end)
        hit.BackgroundTransparency=1
        hit.ZIndex=4
        hit.Interactable=not (placing or moving or preview)
        buildingViews[i]={frame=f,tag=tag,hp=hp}
    end
    if preview then
        local px,py=iso(3,3)
        spriteAt("uniform",px+17,py+12,52,60,32)
    elseif raid then
        for j=1,4 do
            troops[j]=spriteAt("duck",220+j*25,359,38,44,35)
        end
    else
        local b=state.buildings[1]
        local px,py=iso(b.x,b.y)
        spriteAt("duck",px+23,py+33,28,32,21)
    end
    for _,tile in ipairs(tileControls) do
        local b=tile.button
        local available=(placing or moving) and Rules.site(state,tile.x,tile.y,moving and selected or nil)
        b.Visible=available==true
        b.Text="+"
        b.TextColor3=light
        b.BackgroundTransparency=.16
        b.BackgroundColor3=primary
    end
end
local function update()
    local b=state
    wallet.Text=string.format("น้ำผึ้ง %d/%d   •   เพชร %d   •   เหรียญกล้าหาญ %d",
        math.floor(b.honey),Rules.capacity(b),b.gems,b.medals)
    title.Text=raid and "ฐานแมว  •  ชิงไข่ทองคำ" or ("NOVA DUCK   •   ฐานผู้พัน Lv."..b.buildings[1].level)
    if preview then
        title.Text="ป้อมปราการผู้พันทองคำ   •   Lv.9"
        note.Text="ตัวอย่างบ้านพิเศษและชุดกองเกียรติยศ"
        for i,item in ipairs(premiumLayout) do
            buildingViews[i].tag.Text=(showNames[item.kind] or Rules.names[item.kind])
        end
    elseif raid then
        note.Text=string.format("กองเป็ดกำลังบุก ★ %d/5\nแตะอาคารเพื่อเปลี่ยนเป้า",raid.stars)
        wallet.Text=string.format("พลังทัพ %d   •   เหลือ %d วินาที",raid.health,math.max(0,raid.ends-serverTime))
        for i,t in ipairs(raid.targets) do
            buildingViews[i].tag.Text=(t.kind=="hq" and "ฐานแมว" or Rules.names[t.kind]).." "..t.hp
            buildingViews[i].frame.Visible=t.hp>0
            buildingViews[i].hp.Size=UDim2.fromScale(t.hp/t.max,1)
            buildingViews[i].tag.TextColor3=(raid.target==i) and gold or light
        end
        local target=raid.targets[raid.target]
        if target then
            local x,y=iso(target.x,target.y)
            for j,t in ipairs(troops) do
                local dx=(j-2.5)*16
                local dy=math.sin(raid.ticks+j)*4
                TweenService:Create(t,TweenInfo.new(.55),{Position=UDim2.fromOffset(x+dx-17,y+22+dy)}):Play()
            end
        end
    else
        for i,item in ipairs(b.buildings) do
            buildingViews[i].tag.Text=Rules.names[item.kind].." "..item.level
        end
        if resultMessage then note.Text=resultMessage
        elseif Rules.lesson(b)=="well" then note.Text="1/2  เพิ่มน้ำผึ้งให้ฐาน\nแตะปุ่มสีเขียวเพื่อสร้างบ่อ"
        elseif Rules.lesson(b)=="raid" then note.Text="2/2  ชิงไข่ทองคำคืนจากแมว\nกองเป็ดพร้อมแล้ว!"
        elseif menu then note.Text="เลือกอาคารที่ต้องการสร้าง หรือชมตัวอย่างฐาน"
        elseif placing then note.Text="แตะเครื่องหมาย + เพื่อวาง"..Rules.names[placing]
        elseif moving then note.Text="แตะเครื่องหมาย + เพื่อย้ายอาคาร"
        elseif selected then note.Text=Rules.names[b.buildings[selected].kind].."  Lv."..b.buildings[selected].level
        elseif b.readyAt>serverTime then note.Text="กองสำรองพร้อมใน "..(b.readyAt-serverTime).." วินาที"
        else note.Text="น้ำผึ้ง +"..Rules.rate(b).."/นาที   •   แตะอาคารเพื่ออัปหรือย้าย" end
    end
    if not resultMessage and os.clock()<noticeUntil then note.Text=latestNotice end
end
redraw=function() rebuild() renderActions() update() end
local signature=""
remote.OnClientEvent:Connect(function(base,battle,message,now)
    local switched=(not not raid)~=(not not battle)
    local moved=false
    if state then
        moved=#state.buildings~=#base.buildings
        if moving and selected then
            local old=state.buildings[selected]
            local new=base.buildings[selected]
            moved=moved or old.x~=new.x or old.y~=new.y
        end
    end
    if switched or moved then selected=nil placing=nil moving=false menu=false end
    if raid and not battle and message~="" then resultMessage=message end
    state,raid,serverTime=base,battle,now
    if message~="" then latestNotice=message noticeUntil=os.clock()+4
    elseif switched then noticeUntil=0 end
    local keys={tostring(battle~=false),tostring(#base.buildings),tostring(base.troopLevel),tostring(Rules.lesson(base))}
    for _,b in ipairs(base.buildings) do table.insert(keys,string.format("%s/%d/%d/%d",b.kind,b.x,b.y,b.level)) end
    local key=table.concat(keys,",")
    if key~=signature then signature=key redraw() else update() end
end)
layout()
remote:FireServer("sync")
