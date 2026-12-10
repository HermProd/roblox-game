-- Builds a cute rock character: a ball with eyes and rosy cheeks.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RockData = require(ReplicatedStorage.Shared.RockData)

local RockModel = {}

local BLACK = Color3.fromRGB(20, 20, 25)
local WHITE = Color3.new(1, 1, 1)
local PINK = Color3.fromRGB(255, 140, 170)

-- Sticks a small ball onto the rock. `offset` is measured in rock-sizes from the center.
local function addBit(body, size, color, offset, scale)
	local bit = Instance.new("Part")
	bit.Name = "FaceBit"
	bit.Shape = Enum.PartType.Ball
	bit.Size = Vector3.one * size * scale
	bit.Color = color
	bit.Material = Enum.Material.SmoothPlastic
	bit.CanCollide = false
	bit.CanTouch = false
	bit.CanQuery = false
	bit.Massless = true
	bit.CFrame = body.CFrame * CFrame.new(offset * size)

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = body
	weld.Part1 = bit
	weld.Parent = bit

	bit.Parent = body
end

-- Returns a Part (not yet parented). The face looks toward the part's front (-Z).
-- `key` is a rock Id, or a mutated one like "MossyMo@Golden".
function RockModel.Create(key, size)
	local info, mutation = RockData.Parse(key)
	info = info or RockData.Rocks[1]

	local body = Instance.new("Part")
	body.Name = RockData.GetDisplayName(key)
	body.Shape = Enum.PartType.Ball
	body.Size = Vector3.one * size
	body.Color = info.Color
	body.Material = info.Material or Enum.Material.Slate
	body.Transparency = info.Transparency or 0
	body.Reflectance = info.Reflectance or 0

	if mutation and mutation.Name == "Golden" then
		body.Color = info.Color:Lerp(mutation.Color, 0.75)
		body.Material = Enum.Material.Foil
		body.Reflectance = 0.15
		local sparkles = Instance.new("Sparkles")
		sparkles.SparkleColor = mutation.Color
		sparkles.Parent = body
	elseif mutation and mutation.Name == "Rainbow" then
		body.Material = Enum.Material.SmoothPlastic
		CollectionService:AddTag(body, "RainbowRock") -- players' screens cycle its color
		local sparkles = Instance.new("Sparkles")
		sparkles.SparkleColor = Color3.new(1, 1, 1)
		sparkles.Parent = body
	end

	-- eyes
	addBit(body, size, BLACK, Vector3.new(-0.17, 0.1, -0.42), 0.18)
	addBit(body, size, BLACK, Vector3.new(0.17, 0.1, -0.42), 0.18)
	-- sparkle in the eyes
	addBit(body, size, WHITE, Vector3.new(-0.15, 0.14, -0.5), 0.06)
	addBit(body, size, WHITE, Vector3.new(0.19, 0.14, -0.5), 0.06)
	-- cheeks
	addBit(body, size, PINK, Vector3.new(-0.28, -0.05, -0.38), 0.12)
	addBit(body, size, PINK, Vector3.new(0.28, -0.05, -0.38), 0.12)

	return body
end

-- Floating name tag above a part.
function RockModel.AddLabel(part, text, color, height)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Label"
	gui.Size = UDim2.fromOffset(200, 36)
	-- StudsOffset is measured from the camera's view, so the label stays above the part
	-- even when the part is rotated or rolling.
	gui.StudsOffset = Vector3.new(0, height or (part.Size.Y / 2 + 1.5), 0)
	gui.MaxDistance = 120

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Text = text
	label.TextColor3 = color
	label.TextStrokeTransparency = 0
	label.Parent = gui

	gui.Parent = part
	return gui
end

return RockModel
