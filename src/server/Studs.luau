-- Gives a part's top the big blocky stud look (grass, plot floors, walkways).
-- With Config.StudTexture set to the uploaded assets/StudTile.png image id, the top gets that
-- texture; without it, the part falls back to Roblox's small built-in studs.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)

local function textureId()
	local id = Config.StudTexture
	if type(id) == "number" and id > 0 then
		return "rbxassetid://" .. id
	elseif type(id) == "string" and id ~= "" then
		return if id:match("^%d+$") then "rbxassetid://" .. id else id
	end
	return nil
end

-- studsPerTile: how many studs wide one bump is (4 = the chunky look)
return function(part: BasePart, studsPerTile: number?)
	local id = textureId()
	if not id then
		part.TopSurface = Enum.SurfaceType.Studs
		return
	end
	part.TopSurface = Enum.SurfaceType.Smooth
	local old = part:FindFirstChild("StudTexture")
	if old then
		old:Destroy()
	end
	local texture = Instance.new("Texture")
	texture.Name = "StudTexture"
	texture.Texture = id
	texture.Face = Enum.NormalId.Top
	texture.StudsPerTileU = studsPerTile or 4
	texture.StudsPerTileV = studsPerTile or 4
	texture.Parent = part
end
