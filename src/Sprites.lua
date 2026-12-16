-- Decode checked-in art locally; no HTTP calls or Roblox asset IDs are required.
local AssetService=game:GetService("AssetService")
local art=require(script.Parent.Art)
local Sprites={}
local images={}
local spans={}
local function rgb(p,i)
    local start=(i-1)*6+1
    return tonumber(p:sub(start,start+1),16),tonumber(p:sub(start+2,start+3),16),tonumber(p:sub(start+4,start+5),16)
end
local function pixel(data,x,y)
    local k=(y*data.w+x)*2+1
    return tonumber(data.d:sub(k,k+1),16)
end
local function texture(data)
    local img=AssetService:CreateEditableImage({Size=Vector2.new(data.w,data.h)})
    if not img then return false end
    local pixels=buffer.create(data.w*data.h*4)
    for y=0,data.h-1 do
        for x=0,data.w-1 do
            local i=pixel(data,x,y)
            if i>0 then
                local at=(y*data.w+x)*4
                local r,g,b=rgb(data.p,i)
                buffer.writeu8(pixels,at,r)
                buffer.writeu8(pixels,at+1,g)
                buffer.writeu8(pixels,at+2,b)
                buffer.writeu8(pixels,at+3,255)
            end
        end
    end
    img:WritePixelsBuffer(Vector2.zero,img.Size,pixels)
    return img
end
local function fallback(key,data)
    if spans[key] then return spans[key] end
    local group=Instance.new("Frame")
    group.BackgroundTransparency=1
    group.Size=UDim2.fromScale(1,1)
    for y=0,data.h-1 do
        local x=0
        while x<data.w do
            local i=pixel(data,x,y)
            local stop=x+1
            while stop<data.w and pixel(data,stop,y)==i do stop=stop+1 end
            if i>0 then
                local f=Instance.new("Frame")
                f.BorderSizePixel=0
                f.BackgroundColor3=Color3.fromRGB(rgb(data.p,i))
                f.Position=UDim2.fromScale(x/data.w,y/data.h)
                f.Size=UDim2.new((stop-x)/data.w,0,1/data.h,0)
                f.Parent=group
            end
            x=stop
        end
    end
    spans[key]=group
    return group
end
function Sprites.add(parent,key)
    local data=art[key]
    if images[key]==nil then
        local ok,value=pcall(texture,data.full)
        images[key]=ok and value or false
    end
    if images[key] then
        local label=Instance.new("ImageLabel")
        label.BackgroundTransparency=1
        label.Size=UDim2.fromScale(1,1)
        label.ScaleType=Enum.ScaleType.Fit
        label.ImageContent=Content.fromObject(images[key])
        label.Parent=parent
        return label
    end
    local group=fallback(key,data.small):Clone()
    local ratio=Instance.new("UIAspectRatioConstraint")
    ratio.AspectRatio=data.small.w/data.small.h
    ratio.Parent=group
    group.AnchorPoint=Vector2.new(0.5,0.5)
    group.Position=UDim2.fromScale(0.5,0.5)
    group.Parent=parent
    return group
end
return Sprites
