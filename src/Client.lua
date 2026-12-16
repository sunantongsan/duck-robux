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
local cream=rgb(255,249,226)
local ink=rgb(67,50,30)
local orange=rgb(248,154,44)
local function edge(widget,color,thickness)
    local stroke=Instance.new("UIStroke")
    stroke.Color=color
    stroke.Thickness=thickness
    stroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
    stroke.Parent=widget
end
local counters={}
for i=1,3 do
    local c=text(root,"",0,0,1,26,13,ink)
    c.Name="Counter"..i
    c.BackgroundColor3=cream
    c.BackgroundTransparency=.04
    rounded(c,9)
    edge(c,rgb(202,165,96),1.5)
    counters[i]=c
end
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
local armyOpen=false
local siteX,siteY
local redraw
local resultMessage
local primary=rgb(31,109,75)
local latestNotice,noticeUntil="",0
local command
local tileControls={}
local scene=box(field,0,0,690,425,clear,1)
scene.ZIndex=2
local buildingViews={}
local troops={}
local function tileClick(x,y)
    if raid and raid.waiting then command("deploy",x,y) return end
    if raid or preview then return end
    if placing=="tower" and Rules.lesson(state)=="tower" then
        siteX,siteY=x,y
        redraw()
        return
    end
    if placing then command("build",placing,x,y)
    elseif moving then command("move",selected,x,y) end
end
for x=1,Rules.grid do
    for y=1,Rules.grid do
        local px,py=iso(x,y)
        local f=box(field,px-51,py+12,102,58,clear,1)
        local b=button(f,"",25,11,52,33,function() tileClick(x,y) end)
        b.BackgroundTransparency=1
        b.ZIndex=2
        table.insert(tileControls,{button=b,x=x,y=y})
    end
end
local note=text(root,"",0,0,1,38,15,light)
note.Name="ContextHint"
local feedback={
    build="กำลังสร้าง…",move="กำลังย้าย…",upgrade="กำลังอัปอาคาร…",
    troop="กำลังอัปทหาร…",raid="กำลังเข้าฐานแมว…",deploy="กำลังปล่อยเป็ด…",
    focus="กำลังเปลี่ยนเป้า…",retreat="กำลังกลับฐาน…",guideTrain="กำลังฝึกเป็ด…",
    guideDemo="กำลังเปิดค่าย…",skipGuide="กำลังจบบทสอน…",replayGuide="กำลังเริ่มบทสอน…"
}
local sequence,pending=0,nil
command=function(action,a,b,c)
    sequence=sequence+1
    local id=sequence
    pending=feedback[action] and id or nil
    if pending then
        latestNotice=feedback[action]
        noticeUntil=math.huge
        note.Text=latestNotice
        note.Visible=true
        task.delay(5,function()
            if pending==id then
                latestNotice="ยังไม่ได้รับคำตอบจากเซิร์ฟเวอร์"
                note.Text=latestNotice
            end
        end)
    end
    remote:FireServer(action,a,b,c,id)
end
note.TextWrapped=true
note.TextStrokeColor3=rgb(54,62,38)
note.TextStrokeTransparency=.15
local guideFace=box(root,8,38,34,36,cream)
rounded(guideFace,9)
Sprites.add(guideFace,"colonel")
guideFace.Visible=false
local function pointAt(target)
    local hand=text(target,"👇",0,-23,30,24,20,gold)
    hand.Name="GuideHand"
    hand.Position=UDim2.new(.5,-15,0,-23)
    hand.ZIndex=9
end
local actions={}
local function layout()
    local size=root.AbsoluteSize
    if size.X<1 or size.Y<1 then return end
    local gap=6
    local edgeGap=8
    local counterMax=size.X-2*edgeGap-2*gap
    local honeyWidth=math.min(132,math.floor(counterMax*.46))
    local statWidth=math.min(91,math.floor((counterMax-honeyWidth)/2))
    local x=edgeGap
    for i,c in ipairs(counters) do
        local width=i==1 and honeyWidth or statWidth
        c.Position=UDim2.fromOffset(x,edgeGap)
        c.Size=UDim2.fromOffset(width,26)
        x=x+width+gap
    end
    local hintX=state and Rules.lesson(state) and 48 or edgeGap
    note.Position=UDim2.fromOffset(hintX,36)
    note.Size=UDim2.fromOffset(math.min(330,size.X-hintX-edgeGap),42)
    note.TextXAlignment=Enum.TextXAlignment.Left
    local rightWidth=0
    local leftCount=0
    for _,entry in ipairs(actions) do
        if entry.right then rightWidth=math.min(132,math.floor(size.X*.32))
        else leftCount=leftCount+1 end
    end
    local available=size.X-2*edgeGap-(rightWidth>0 and rightWidth+gap or 0)
    local columns=math.max(1,math.min(leftCount,math.floor((available+gap)/84)))
    local width=math.min(126,math.floor((available-gap*(columns-1))/columns))
    local n=0
    for _,entry in ipairs(actions) do
        local b=entry.button
        if entry.right then
            b.Size=UDim2.fromOffset(rightWidth,52)
            b.Position=UDim2.new(1,-edgeGap-rightWidth,1,-edgeGap-52)
        else
            local col=n%columns
            local line=math.floor(n/columns)
            b.Size=UDim2.fromOffset(width,44)
            b.Position=UDim2.new(0,edgeGap+col*(width+gap),1,-edgeGap-44-line*(44+gap))
            n=n+1
        end
    end
    local map=viewport.AbsoluteSize
    if map.X<1 or map.Y<1 then return end
    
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
    -- Keep targets between the corner controls while the grass fills the whole screen.
    local reservedTop=state and Rules.lesson(state) and 74 or 40
    local reservedBottom=math.max(56,math.ceil(leftCount/columns)*50+edgeGap)
    local playableH=math.max(30,size.Y-reservedTop-reservedBottom)
    local scale=math.max(.1,math.min((size.X-12)/(right-left),playableH/(bottom-top),2.6))
    fieldScale.Scale=scale
    field.AnchorPoint=Vector2.zero
    local safe=root.AbsolutePosition-viewport.AbsolutePosition
    local fieldX=safe.X+(size.X-(left+right)*scale)/2
    local fieldY=safe.Y+reservedTop+(playableH-(top+bottom)*scale)/2
    field.Position=UDim2.fromOffset(fieldX,fieldY)
    local cx,cy=fieldX+345*scale,fieldY+230*scale
    local w=math.max(820*scale,2*cx,2*(map.X-cx),4*cy,4*(map.Y-cy))
    ground.Position=UDim2.fromOffset(cx,cy)
    ground.Size=UDim2.fromOffset(math.ceil(w),math.ceil(w/2))
end
root:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
viewport:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
root:GetPropertyChangedSignal("AbsolutePosition"):Connect(layout)
local function clearActions()
    for _,entry in ipairs(actions) do entry.button:Destroy() end
    actions={}
end
local function action(label,fn,color,right,point)
    local b=button(root,label,0,0,110,44,fn,color or cream)
    b.TextColor3=color==primary and light or ink
    edge(b,color==orange and rgb(178,105,34) or rgb(202,165,96),2)
    if point then pointAt(b) end
    table.insert(actions,{button=b,right=right})
end
local function choose(value)
    menu=false
    armyOpen=false
    siteX,siteY=nil,nil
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
        if raid.waiting then
            action("ปล่อยกองเป็ด",function() command("deploy",Rules.grid,3) end,orange,true,true)
        end
        action("ถอนกองทัพ",function() command("retreat") end)
    elseif lesson then
        if lesson=="tower" then
            if placing then
                action("✓ วางป้อม",function() command("build","tower",siteX,siteY) end,primary,false,true)
            elseif menu then
                action("หนังสติ๊กยักษ์ ฟรี",function()
                    siteX,siteY=Rules.guideSite(state)
                    pickSite("tower")
                end,primary,false,true)
            else
                action("🔨 สร้าง",function() menu=true redraw() end,nil,false,true)
            end
        elseif lesson=="demo" then
            action("ไปฝึกทหาร",function() command("guideDemo") end,primary,false,true)
        elseif not armyOpen then
            action("กองทัพ",function() armyOpen=true redraw() end,nil,false,true)
            if lesson=="raid" then
                action("⚔ บุก!",function() command("raid") end,orange,true,true)
            end
        else
            if (state.guideDucks or 0)<4 then
                action("ฝึกเป็ดส้อม",function() command("guideTrain") end,primary,false,lesson=="train")
            end
            if lesson=="raid" then
                action("พาเป็ดไปบุก",function() command("raid") end,orange,true,true)
            end
        end
        action("ข้ามการสอน",function()
            menu=false armyOpen=false placing=nil siteX=nil siteY=nil
            command("skipGuide")
        end)
    elseif placing or moving then
        action("ยกเลิก",function() choose(nil) end)
    elseif selected then
        local b=state.buildings[selected]
        local price=Rules.upgradePrice(b)
        if price then action("อัป "..price.." น้ำผึ้ง",function() command("upgrade",selected) end,primary) end
        action("ย้าย",function() moving=true redraw() end)
        if b.kind=="camp" and Rules.troopPrice(state) then
            action("อัปทหาร "..Rules.troopPrice(state).." เพชร",function() command("troop") end)
        end
        action("กลับ",function() choose(nil) end)
    elseif menu then
        for _,kind in ipairs({"pump","tank","tower"}) do
            if Rules.count(state,kind)<Rules.limit(state,kind) then
                local price=Rules.buildPrice(state,kind)
                action(Rules.names[kind].." "..(price==0 and "ฟรี" or price.." น้ำผึ้ง"),function() menu=false pickSite(kind) end)
            end
        end
        action("สอนเล่นอีกครั้ง",function() menu=false command("replayGuide") end)
        action("ชมฐาน Lv.9",function() preview=true choose(nil) end)
        action("กลับ",function() choose(nil) end)
    else
        action("🔨 สร้าง",function() menu=true redraw() end)
        action("กองทัพ",function()
            for i,b in ipairs(state.buildings) do
                if b.kind=="camp" then choose(i) return end
            end
        end)
        action("⚔ บุก!",function() command("raid") end,orange,true)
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
            if raid then command("focus",i)
            elseif not placing and not moving and not Rules.lesson(state) and not resultMessage then choose(i) end
        end)
        hit.BackgroundTransparency=1
        hit.ZIndex=4
        buildingViews[i]={frame=f,tag=tag,hp=hp,hit=hit}
    end
    if placing=="tower" and siteX then
        local px,py=iso(siteX,siteY)
        local ghost=spriteAt("tower",px-43,py-43,86,86,32)
        local outline=box(ghost,0,0,86,86,clear,1)
        edge(outline,primary,3)
    end
    if not raid and not preview and Rules.lesson(state)=="demo" then
        for _,b in ipairs(state.buildings) do
            if b.kind=="tower" then
                local x,y=iso(b.x,b.y)
                local cat=text(scene,"🐱",x+18,y-22,44,44,27,light)
                cat.ZIndex=35
                local shot=box(scene,x-4,y-9,9,9,ink)
                rounded(shot,5)
                shot.ZIndex=36
                TweenService:Create(shot,TweenInfo.new(.7,Enum.EasingStyle.Linear,Enum.EasingDirection.Out,-1,false,.3),
                    {Position=UDim2.fromOffset(x+36,y-3)}):Play()
                break
            end
        end
    end
    if preview then
        local px,py=iso(3,3)
        spriteAt("uniform",px+17,py+12,52,60,32)
    elseif raid then
        for j=1,(raid.waiting and 0 or raid.ducks or 4) do
            local x,y=220+j*25,359
            if raid.spawnX then x,y=iso(raid.spawnX,raid.spawnY) end
            troops[j]=spriteAt("duck",x,y,38,44,35)
        end
    else
        local b=state.buildings[1]
        local px,py=iso(b.x,b.y)
        spriteAt("duck",px+23,py+33,28,32,21)
    end
end
local function refreshTargets()
    for i,view in ipairs(buildingViews) do
        view.tag.Visible=preview or (not not raid) or selected==i
        view.hit.Interactable=not (placing or moving or preview or (raid and raid.waiting))
    end
    for _,tile in ipairs(tileControls) do
        local b=tile.button
        local available=(placing or moving) and Rules.site(state,tile.x,tile.y,moving and selected or nil)
        local landing=raid and raid.waiting and (tile.x==1 or tile.y==1 or tile.x==Rules.grid or tile.y==Rules.grid)
        b.Visible=available==true or landing==true
        b.Parent.ZIndex=b.Visible and 3 or 1
        b.Text=landing and "↓" or "+"
        if landing and tile.x==Rules.grid and tile.y==3 then b.Text="👇" end
        b.TextColor3=light
        b.BackgroundTransparency=.16
        b.BackgroundColor3=primary
    end
end
local function update()
    local b=state
    counters[1].Text=string.format("🍯 %d/%d",math.floor(b.honey),Rules.capacity(b))
    counters[2].Text="💎 "..b.gems
    counters[3].Text="🏅 "..b.medals
    local lesson=Rules.lesson(b)
    guideFace.Visible=lesson~=nil and not resultMessage and (not raid or raid.waiting)
    if preview then
        note.Text="ฐานผู้พันทองคำ Lv.9"
        for i,item in ipairs(premiumLayout) do
            buildingViews[i].tag.Text=(showNames[item.kind] or Rules.names[item.kind])
        end
    elseif raid then
        note.Text=raid.waiting and "แตะ ปล่อยกองเป็ด หรือเลือกลูกศรรอบฐานแมว" or "แตะอาคารแมวเพื่อเปลี่ยนเป้า"
        counters[1].Text="พลังทัพ "..raid.health
        counters[2].Text=raid.waiting and "รอปล่อยเป็ด" or math.max(0,raid.ends-serverTime).." วิ"
        counters[3].Text="★ "..raid.stars.."/5"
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
        elseif lesson=="tower" then
            if placing then note.Text="แตะ + เพื่อเลือกช่อง แล้วกด ✓ วางป้อม"
            elseif menu then note.Text="เลือกหนังสติ๊กยักษ์ ป้อมแรกสร้างฟรี"
            else note.Text="แตะ 🔨 สร้าง เพื่อวางป้อมป้องกันฐาน" end
        elseif lesson=="demo" then note.Text="ดูหนังสติ๊กยิงแมว! ต่อไปลองฝึกกองเป็ด"
        elseif lesson=="train" then
            note.Text=armyOpen and "แตะฝึกเป็ดส้อม เพื่อเพิ่มทหารตัวแรก" or "แตะ กองทัพ เพื่อฝึกเป็ดส้อม"
        elseif lesson=="raid" then
            note.Text=string.format("เป็ดพร้อม %d/4 ตัว • ฝึกเพิ่มได้ หรือแตะบุก!",b.guideDucks or 0)
        elseif menu then note.Text="เลือกอาคารที่ต้องการสร้าง หรือชมตัวอย่างฐาน"
        elseif placing then note.Text="แตะเครื่องหมาย + เพื่อวาง"..Rules.names[placing]
        elseif moving then note.Text="แตะเครื่องหมาย + เพื่อย้ายอาคาร"
        elseif selected then note.Text=Rules.names[b.buildings[selected].kind].."  Lv."..b.buildings[selected].level
        elseif b.readyAt>serverTime then note.Text="กองสำรองพร้อมใน "..(b.readyAt-serverTime).." วินาที"
        else note.Text="" end
    end
    if not resultMessage and os.clock()<noticeUntil then note.Text=latestNotice end
    note.Visible=note.Text~=""
end
local sceneKey
redraw=function()
    local keys={tostring(preview),tostring(raid~=false and raid~=nil),tostring(raid and raid.waiting),
        tostring(raid and raid.ducks),tostring(placing=="tower" and siteX~=nil),
        tostring(siteX),tostring(siteY),tostring(Rules.lesson(state)=="demo")}
    for _,b in ipairs(raid and raid.targets or state.buildings) do
        table.insert(keys,string.format("%s/%d/%d",b.kind,b.x,b.y))
    end
    local key=table.concat(keys,",")
    if key~=sceneKey then
        sceneKey=key
        rebuild()
    end
    refreshTargets()
    renderActions()
    update()
end
local signature=""
remote.OnClientEvent:Connect(function(base,battle,message,now,ack)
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
    if switched or moved then selected=nil placing=nil moving=false menu=false armyOpen=false siteX=nil siteY=nil end
    if raid and not battle and message~="" then resultMessage=message end
    state,raid,serverTime=base,battle,now
    if ack~=nil and ack==pending then pending=nil noticeUntil=0 end
    if message~="" then latestNotice=message noticeUntil=os.clock()+4
    elseif switched then noticeUntil=0 end
    local keys={tostring(battle~=false),tostring(#base.buildings),tostring(base.troopLevel),tostring(Rules.lesson(base)),tostring(base.guideDucks),tostring(battle and battle.waiting)}
    for _,b in ipairs(base.buildings) do table.insert(keys,string.format("%s/%d/%d/%d",b.kind,b.x,b.y,b.level)) end
    local key=table.concat(keys,",")
    if key~=signature then signature=key redraw() else update() end
end)
layout()
command("sync")
