-- The special residence and the ceremonial outfit are independent Studio models.
local Premium={}
local navy=Color3.fromRGB(30,54,99)
local gold=Color3.fromRGB(255,196,70)
local ivory=Color3.fromRGB(236,217,174)
local red=Color3.fromRGB(160,33,45)
local amber=Color3.fromRGB(242,156,39)
local yellow=Color3.fromRGB(255,214,87)
local black=Color3.fromRGB(29,32,37)
local function part(parent,name,sz,x,y,z,col,shape,rz)
    local p=Instance.new("Part")
    p.Name=name
    p.Anchored=true
    p.CanCollide=false
    p.CastShadow=true
    p.Size=sz
    p.CFrame=CFrame.new(x,y,z)*CFrame.Angles(0,0,math.rad(rz or 0))
    p.Color=col
    p.Material=(col==gold) and Enum.Material.Metal or Enum.Material.SmoothPlastic
    p.Shape=shape or Enum.PartType.Block
    p.Parent=parent
    return p
end
local function block(m,n,x,y,z,w,h,d,c)
    return part(m,n,Vector3.new(w,h,d),x,y,z,c)
end
local function oval(m,n,x,y,z,w,h,d,c,angle)
    return part(m,n,Vector3.new(w,h,d),x,y,z,c,Enum.PartType.Ball,angle)
end
local function crest(m,x,y,z,k)
    oval(m,"Golden egg",x,y,z,.52*k,.78*k,.22*k,gold)
    for _,side in ipairs({-1,1}) do
        for i=1,3 do
            oval(m,"Wing feather",x+side*(.26+i*.11)*k,y+(i*.10-.15)*k,z,
                (.6+i*.08)*k,.16*k,.14*k,gold,side*(16+i*6))
        end
    end
end
local function roof(m,y,w,d,h)
    local rings=6
    for i=0,rings-1 do
        local f=1-i/(rings+1)
        block(m,"Navy roof tile course",0,y+i*h/rings,0,w*f,.31,d*f,i==0 and gold or navy)
    end
end
function Premium.residence()
    local m=Instance.new("Model")
    m.Name="Golden Wing Residence"
    block(m,"Foundation",0,.18,0,9.4,.36,8.1,ivory)
    block(m,"Walls",0,1.65,0,7.6,2.8,6.3,ivory)
    for _,x in ipairs({-3.6,3.6}) do
        for _,z in ipairs({-3,3}) do block(m,"Corner column",x,1.7,z,.4,3.1,.4,gold) end
        block(m,"Window",x*.68,1.85,3.17,1.05,1.15,.12,navy)
        block(m,"Window mullion",x*.68,1.85,3.27,.10,1.15,.12,gold)
    end
    block(m,"Entry",0,1.25,3.21,1.8,2.3,.22,navy)
    block(m,"Front steps",0,.23,3.7,2.9,.45,1.1,ivory)
    roof(m,3.16,9.6,7.9,1.8)
    block(m,"Lantern tower",0,5,0,3.8,1.55,3,ivory)
    block(m,"Lantern window",0,5.1,1.53,1.8,.68,.1,navy)
    roof(m,5.85,5.3,4.4,1.25)
    oval(m,"Golden egg finial",0,7.32,0,.51,.88,.51,gold)
    crest(m,0,3.69,3.65,1.45)
    return m
end
function Premium.commander()
    local m=Instance.new("Model")
    m.Name="Commander"
    oval(m,"Body",0,1.23,0,1.65,1.9,1.38,yellow)
    oval(m,"Head",0,2.9,0,1.86,1.8,1.62,yellow)
    oval(m,"Bill",0,2.64,.84,1.18,.42,.82,amber)
    for _,s in ipairs({-1,1}) do
        oval(m,"Eye",s*.38,3.07,.72,.21,.28,.15,black)
        oval(m,"Eye shine",s*.38-.03,3.13,.80,.07,.07,.04,ivory)
        oval(m,"Foot",s*.47,.18,.23,.70,.30,.93,amber)
    end
    local suit=Instance.new("Model")
    suit.Name="Honor Guard Uniform"
    suit.Parent=m
    oval(suit,"Navy coat",0,1.35,0,1.78,1.65,1.50,navy)
    oval(suit,"Short red cape",0,1.38,-.54,2.23,1.63,.68,red)
    for _,s in ipairs({-1,1}) do
        oval(suit,"Sleeve",s*.80,1.33,.01,.46,1.09,.62,navy,s*13)
        oval(suit,"Gold epaulette",s*.78,1.89,.01,.55,.25,.68,gold)
    end
    oval(suit,"Cap",0,3.65,.01,2,.77,1.69,navy)
    oval(suit,"Cap band",0,3.49,.13,1.92,.17,1.59,gold)
    oval(suit,"Visor",0,3.43,.72,1.67,.17,.89,navy)
    crest(suit,0,3.72,.84,.60)
    crest(suit,-.32,1.57,.70,.39)
    return m
end
function Premium.draw(frame,kind)
    local viewport=Instance.new("ViewportFrame")
    viewport.BackgroundTransparency=1
    viewport.Size=UDim2.fromScale(1,1)
    viewport.Ambient=Color3.fromRGB(177,185,195)
    viewport.LightColor=Color3.fromRGB(255,239,198)
    viewport.LightDirection=Vector3.new(-1,-1,-.6)
    viewport.Parent=frame
    local house=kind=="premiumHQ"
    local m=house and Premium.residence() or Premium.commander()
    m.Parent=viewport
    local camera=Instance.new("Camera")
    local aim=Vector3.new(0,house and 3 or 1.9,0)
    camera.FieldOfView=31
    camera.CFrame=CFrame.lookAt(aim+(house and Vector3.new(11,10,17) or Vector3.new(2.5,1.2,7.5)),aim)
    camera.Parent=viewport
    viewport.CurrentCamera=camera
end
return Premium
