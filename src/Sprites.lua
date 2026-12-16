-- Every ImageLabel references the same uploaded full-color texture.
local regions = require(script.Parent.Art)
local Sprites = {}
function Sprites.add(parent, key)
    local region = assert(regions[key], key)
    local image = Instance.new("ImageLabel")
    image.Name = key
    image.BackgroundTransparency = 1
    image.Size = UDim2.fromScale(1, 1)
    image.ScaleType = Enum.ScaleType.Fit
    image.Image = "rbxassetid://80839695266371"
    image.ImageRectOffset = Vector2.new(region[1], region[2])
    image.ImageRectSize = Vector2.new(region[3], region[4])
    image.Parent = parent
    return image
end
local rows={hq=0,barracks=1,camp=2,workshop=3,herohall=4,lab=5,honeypump=6,veggieblender=7,syrupstove=8,honeyjar=9,veggiejar=10,syrupjar=11}
local extras={fitness=0,carrottower=1,mortar=2,watergun=3,chili=4}
local existing={slingshot="tower",boxtower="lookout",flamecrew="flame"}
local combatAtlas="rbxassetid://131551094143385"
local troopRows={}
for i,k in ipairs({"fork","sling","giant","thief","bomber","digger","balloon","chef","nurse","plane","prop","pot","kite","mop","pig","egret","witch","fan","dog","cat_spatula","cat_pan","cat_king","colonel"}) do troopRows[k]=i-1 end
function Sprites.pose(image,k,dir,phase)
    local row=troopRows[k] or troopRows.colonel
    image.ImageRectOffset=Vector2.new((dir*4+phase)*32,row*32)
end
function Sprites.troop(parent,k)
    local image=Instance.new("ImageLabel")
    image.BackgroundTransparency=1
    image.Size=UDim2.fromScale(1,1)
    image.Image=combatAtlas
    image.ImageRectSize=Vector2.new(32,32)
    Sprites.pose(image,k,2,0)
    image.Parent=parent
    return image
end
function Sprites.wall(parent,level,part)
    local image=Instance.new("ImageLabel")
    image.BackgroundTransparency=1
    image.Size=UDim2.fromScale(1,1)
    image.Image=combatAtlas
    image.ImageRectOffset=Vector2.new((math.clamp(level,1,6)-1)*144+part*48+1,769)
    image.ImageRectSize=Vector2.new(46,46)
    image.Parent=parent
    return image
end
function Sprites.building(parent,k,lv)
    if existing[k] then return Sprites.add(parent,existing[k]) end
    if k=="wall" then
        return Sprites.wall(parent,lv,0)
    end
    local image=Instance.new("ImageLabel")
    image.BackgroundTransparency=1
    image.Size=UDim2.fromScale(1,1)
    image.Image="rbxassetid://132336796539963"
    if rows[k] then
        image.ImageRectOffset=Vector2.new(1+64*(math.clamp(lv,1,15)-1),1+64*rows[k])
        image.ImageRectSize=Vector2.new(62,62)
    else
        image.ImageRectOffset=Vector2.new(1+128*assert(extras[k]),769)
        image.ImageRectSize=Vector2.new(126,126)
    end
    image.Parent=parent
    return image
end
return Sprites
