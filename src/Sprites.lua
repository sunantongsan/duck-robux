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
return Sprites
