-- Shared UI building blocks: colors, fonts, little helpers and the rock face icon.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RockData = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RockData"))

local UIKit = {}

local FONT = Enum.Font.FredokaOne
local DARK = Color3.fromRGB(30, 30, 45)
local WHITE = Color3.new(1, 1, 1)
local GOLD = Color3.fromRGB(255, 210, 70)

-- Small helper: new("Frame", { props }, { children })
local function new(className, props, children)
	local inst = Instance.new(className)
	for key, value in props do
		if key ~= "Parent" then
			inst[key] = value
		end
	end
	for _, child in children or {} do
		child.Parent = inst
	end
	inst.Parent = props.Parent
	return inst
end

local function rounded(radius)
	return new("UICorner", { CornerRadius = radius or UDim.new(0, 12) })
end

local function outline(thickness)
	return new("UIStroke", { Thickness = thickness or 3, Color = DARK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end

local function text(props)
	props.BackgroundTransparency = 1
	props.Font = FONT
	props.TextColor3 = props.TextColor3 or WHITE
	props.TextScaled = true
	return new("TextLabel", props, { new("UIStroke", { Thickness = 2, Color = DARK }) })
end

local function formatNumber(n)
	local s = tostring(math.floor(n))
	local withCommas = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if withCommas:sub(1, 1) == "," then
		withCommas = withCommas:sub(2)
	end
	return withCommas
end

-- A little rock face made of UI circles. Returns the body frame.
local function rockFace(size, parent)
	local circle = UDim.new(0.5, 0)
	local body = new("Frame", {
		Name = "Face",
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = Color3.fromRGB(140, 140, 145),
		Parent = parent,
	}, { rounded(circle), outline(2) })
	for _, x in { 0.32, 0.68 } do
		new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(x, 0.42),
			Size = UDim2.fromScale(0.17, 0.17),
			BackgroundColor3 = Color3.fromRGB(20, 20, 25),
			Parent = body,
		}, { rounded(circle) })
	end
	-- little smile
	new("Frame", {
		Name = "Mouth",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.64),
		Size = UDim2.fromScale(0.22, 0.09),
		BackgroundColor3 = Color3.fromRGB(70, 30, 40),
		Parent = body,
	}, { rounded(circle) })
	for _, x in { 0.2, 0.8 } do
		new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(x, 0.62),
			Size = UDim2.fromScale(0.15, 0.1),
			BackgroundColor3 = Color3.fromRGB(255, 140, 170),
			BackgroundTransparency = 0.2,
			Parent = body,
		}, { rounded(circle) })
	end
	return body
end

local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 90, 90)),
	ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 220, 80)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(100, 230, 120)),
	ColorSequenceKeypoint.new(0.75, Color3.fromRGB(90, 170, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(220, 110, 255)),
})

-- Colors a rock face for a rock key, including Golden/Rainbow mutations.
local function paintFace(face, key)
	local rock, mutation = RockData.Parse(key)
	local old = face:FindFirstChild("Rainbow")
	if old then
		old:Destroy()
	end
	if not rock then
		return
	end
	if mutation and mutation.Name == "Rainbow" then
		face.BackgroundColor3 = WHITE
		new("UIGradient", { Name = "Rainbow", Color = RAINBOW, Rotation = 45, Parent = face })
	elseif mutation then
		face.BackgroundColor3 = rock.Color:Lerp(mutation.Color, 0.75)
	else
		face.BackgroundColor3 = rock.Color
	end
end

-- Only one big menu (My Rocks, Index, Mutation Station) is open at a time.
local menus = {} -- [name] = function that closes it
function UIKit.RegisterMenu(name, close)
	menus[name] = close
end
function UIKit.MenuOpened(name)
	for otherName, close in menus do
		if otherName ~= name then
			close()
		end
	end
end

UIKit.FONT = FONT
UIKit.DARK = DARK
UIKit.WHITE = WHITE
UIKit.GOLD = GOLD
UIKit.new = new
UIKit.rounded = rounded
UIKit.outline = outline
UIKit.text = text
UIKit.formatNumber = formatNumber
UIKit.rockFace = rockFace
UIKit.paintFace = paintFace

return UIKit
