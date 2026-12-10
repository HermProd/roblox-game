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
	return new("UIStroke", { Thickness = thickness or 3.5, Color = DARK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end

local function text(props)
	props.BackgroundTransparency = 1
	props.Font = FONT
	props.TextColor3 = props.TextColor3 or WHITE
	props.TextScaled = true
	return new("TextLabel", props, { new("UIStroke", { Thickness = 2.5, Color = DARK }) })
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

---------------------------------------------------------------- The game's UI style
-- Chunky simulator style: thick dark outlines, glossy gradients, colored title bars on dark panels,
-- square icon buttons with a label on the left of the screen.

local BODY = Color3.fromRGB(38, 40, 54) -- panel insides
local function shade(color, amount) -- amount < 0 darker, > 0 lighter
	if amount < 0 then
		return color:Lerp(Color3.new(0, 0, 0), -amount)
	end
	return color:Lerp(Color3.new(1, 1, 1), amount)
end

-- A gradient tints a button's text too, so glossy buttons draw their text on a label on top
-- instead (kept in sync with the button's own text settings).
local TEXT_PROPS = { "Text", "TextColor3", "TextScaled", "TextSize", "FontFace", "TextXAlignment", "TextYAlignment", "RichText", "TextWrapped" }
local strokeText -- defined below
local function textProxy(target)
	if target:FindFirstChild("TextProxy") then
		return
	end
	local proxy = Instance.new("TextLabel")
	proxy.Name = "TextProxy"
	proxy.BackgroundTransparency = 1
	proxy.Size = UDim2.fromScale(1, 1)
	proxy.Active = false
	proxy.ZIndex = target.ZIndex
	for _, property in TEXT_PROPS do
		proxy[property] = target[property]
		target:GetPropertyChangedSignal(property):Connect(function()
			proxy[property] = target[property]
		end)
	end
	target:GetPropertyChangedSignal("ZIndex"):Connect(function()
		proxy.ZIndex = target.ZIndex
	end)
	target.TextTransparency = 1
	proxy.Parent = target
	strokeText(proxy, 2.5)
end

-- Glossy look for a colored button or tile: lighter on top, darker at the bottom
local gloss
gloss = function(target, color)
	local old = target:FindFirstChild("Gloss")
	if old then
		old:Destroy()
	end
	color = color or target.BackgroundColor3
	target.BackgroundColor3 = WHITE
	if target:IsA("TextButton") or target:IsA("TextLabel") then
		textProxy(target)
	end
	if not target:GetAttribute("Glossy") then
		-- if the code changes its color later, keep the glossy look in the new color
		target:SetAttribute("Glossy", true)
		target:GetPropertyChangedSignal("BackgroundColor3"):Connect(function()
			if target.BackgroundColor3 ~= WHITE then
				gloss(target, target.BackgroundColor3)
			end
		end)
	end
	new("UIGradient", {
		Name = "Gloss",
		Rotation = 90,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, shade(color, 0.25)),
			ColorSequenceKeypoint.new(0.5, color),
			ColorSequenceKeypoint.new(1, shade(color, -0.25)),
		}),
		Parent = target,
	})
end

-- Changes a glossy button's color (use this instead of setting BackgroundColor3)
local function setColor(target, color)
	gloss(target, color)
end

-- Bold white text with a thick dark outline (on buttons the outline goes around the button,
-- so the text gets Roblox's own text outline instead)
strokeText = function(label, thickness)
	label.Font = FONT
	local proxy = label:FindFirstChild("TextProxy")
	if proxy then
		label = proxy
	end
	if label:IsA("TextButton") then
		label.TextStrokeColor3 = DARK
		label.TextStrokeTransparency = 0
		return
	end
	local stroke = label:FindFirstChildOfClass("UIStroke")
	if not stroke then
		stroke = new("UIStroke", { Color = DARK, Parent = label })
	end
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	stroke.Thickness = thickness or 2.5
	stroke.Color = DARK
	label.TextStrokeTransparency = 1
end

-- A red "!" (or a number) bubble on the corner of a button
local function badge(parent, label)
	local bubble = new("Frame", {
		Name = "Badge",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -6, 0, 6),
		Size = UDim2.fromOffset(26, 26),
		BackgroundColor3 = Color3.fromRGB(235, 45, 45),
		Visible = false,
		ZIndex = 5,
		Parent = parent,
	}, { rounded(UDim.new(0.5, 0)), new("UIStroke", { Thickness = 2.5, Color = WHITE }) })
	local textLabel = text({ Name = "Text", Size = UDim2.fromScale(1, 1), Text = label or "!", ZIndex = 6, Parent = bubble })
	return bubble, textLabel
end

-- A slanted ribbon tag on a corner, like "FREE" or "NEW"
local function ribbon(parent, label, color)
	local tag = new("Frame", {
		Name = "Ribbon",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.78, 0, 0, 4),
		Size = UDim2.fromOffset(58, 22),
		Rotation = 12,
		ZIndex = 5,
		Parent = parent,
	}, { rounded(UDim.new(0, 8)), new("UIStroke", { Thickness = 2.5, Color = DARK }) })
	gloss(tag, color or Color3.fromRGB(110, 220, 70))
	text({ Size = UDim2.fromScale(1, 1), Text = label, ZIndex = 6, Parent = tag })
	return tag
end

-- Square buttons in two small groups: the main menus on the left (Shop, Gifts, Index, My Rocks,
-- Daily) and the plot / extra ones on the right (Quests, Customize, Visit, My Plot, Music)
local TILE = 72
local docks = {}
local function getDock(side)
	if docks[side] then
		return docks[side]
	end
	local Players = game:GetService("Players")
	local gui = new("ScreenGui", { Name = "Dock" .. side, ResetOnSpawn = false, DisplayOrder = 1, Parent = Players.LocalPlayer:WaitForChild("PlayerGui") })
	local left = side == "Left"
	local dock = new("Frame", {
		AnchorPoint = Vector2.new(left and 0 or 1, 0.5),
		Position = left and UDim2.new(0, 12, 0.42, 0) or UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.fromOffset(TILE * 2 + 10, (TILE + 12) * 3),
		BackgroundTransparency = 1,
		Parent = gui,
	}, {
		new("UIGridLayout", {
			CellSize = UDim2.fromOffset(TILE, TILE),
			CellPadding = UDim2.fromOffset(10, 12),
			SortOrder = Enum.SortOrder.LayoutOrder,
			HorizontalAlignment = left and Enum.HorizontalAlignment.Left or Enum.HorizontalAlignment.Right,
			VerticalAlignment = Enum.VerticalAlignment.Center,
		}),
	})
	docks[side] = dock
	-- shrink it on small screens (phones)
	local scale = new("UIScale", { Parent = dock })
	local function fit()
		local camera = workspace.CurrentCamera
		local height = camera and camera.ViewportSize.Y or 800
		scale.Scale = math.clamp((height - 150) / 500, 0.55, 1)
	end
	fit()
	if workspace.CurrentCamera then
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	end
	return dock
end

-- A drawn rock with a little face (the rock emoji doesn't show on every device)
local function rockIcon(props)
	local icon = new("Frame", props)
	icon.BackgroundTransparency = 1
	local body = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.55),
		Size = UDim2.fromScale(0.85, 0.7),
		BackgroundColor3 = Color3.fromRGB(165, 160, 175),
		Parent = icon,
	}, { new("UICorner", { CornerRadius = UDim.new(0.45, 0) }), new("UIStroke", { Thickness = 3, Color = DARK }) })
	new("Frame", { Position = UDim2.fromScale(0.15, 0.1), Size = UDim2.fromScale(0.45, 0.22), BackgroundColor3 = WHITE, BackgroundTransparency = 0.45, Parent = body }, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	new("Frame", { Position = UDim2.fromScale(0.62, 0.6), Size = UDim2.fromScale(0.22, 0.2), BackgroundColor3 = Color3.fromRGB(120, 115, 130), Parent = body }, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	for _, x in { 0.3, 0.55 } do
		new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, 0.45), Size = UDim2.fromScale(0.1, 0.18), BackgroundColor3 = DARK, Parent = body }, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	end
	return icon
end

-- A drawn gold coin (the coin emoji doesn't show on every device)
local function coinIcon(props)
	local coin = new("Frame", props)
	coin.BackgroundColor3 = Color3.fromRGB(255, 200, 40)
	new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = coin })
	new("UIStroke", { Thickness = 3, Color = DARK, Parent = coin })
	new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.7, 0.7), BackgroundColor3 = Color3.fromRGB(255, 225, 90), Parent = coin }, {
		new("UICorner", { CornerRadius = UDim.new(1, 0) }),
		new("UIStroke", { Thickness = 2, Color = Color3.fromRGB(215, 150, 20) }),
	})
	local mark = text({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.6, 0.6), Text = "$", TextColor3 = Color3.fromRGB(200, 130, 10), Parent = coin })
	mark.ZIndex = coin.ZIndex + 1
	for _, child in mark:GetChildren() do
		if child:IsA("UIStroke") then
			child:Destroy()
		end
	end
	return coin
end

-- A square icon button on the left: big icon, label at the bottom. Set its label with button:SetAttribute("Label", ...)
local function dockButton(label, icon, color, order, parent)
	local button = new("TextButton", {
		Name = label,
		LayoutOrder = order or 0,
		Size = UDim2.fromOffset(TILE, TILE),
		Text = "",
		AutoButtonColor = true,
		Parent = parent or getDock((order or 0) <= 4.5 and "Left" or "Right"),
	}, { rounded(UDim.new(0, 16)), new("UIStroke", { Thickness = 3.5, Color = DARK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) })
	gloss(button, color)
	-- a light inner border for a shiny edge
	new("Frame", { Name = "Shine", Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 0.42, 0), BackgroundColor3 = WHITE, BackgroundTransparency = 0.78, Parent = button }, { rounded(UDim.new(0, 12)) })
	if icon == "ROCK" then
		rockIcon({ Name = "Icon", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.new(0.66, 0, 0.52, 0), Rotation = -6, Parent = button })
	else
		text({ Name = "Icon", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 2), Size = UDim2.new(0.82, 0, 0.62, 0), Text = icon, Rotation = -6, Parent = button })
	end
	local name = text({ Name = "Label", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 6), Size = UDim2.new(1.1, 0, 0.36, 0), Text = label, ZIndex = 2, Parent = button })
	strokeText(name, 3)
	button:SetAttribute("Label", label)
	button:GetAttributeChangedSignal("Label"):Connect(function()
		name.Text = button:GetAttribute("Label")
	end)
	return button
end

-- Turns a plain menu frame into the game's window style: dark body, a glossy colored title bar
-- with the title (and an icon), and a red X close button. Things under the title move down a little.
--   opts = { title = TextLabel, close = TextButton, color = Color3, icon = "📖" }
local HEADER = 58
local function skinPanel(panel, opts)
	panel.BackgroundColor3 = BODY
	panel.ClipsDescendants = false
	for _, child in panel:GetChildren() do
		if child:IsA("UIGradient") then
			child:Destroy()
		elseif child:IsA("UIStroke") then
			child.Thickness = 4
			child.Color = DARK
		elseif child:IsA("UICorner") then
			child.CornerRadius = UDim.new(0, 18)
		end
	end
	-- push the rest of the window down below the title bar (also things added to it later)
	local shift = 16
	local function moveDown(child)
		if child:IsA("GuiObject") and child ~= opts.title and child ~= opts.close and not child:GetAttribute("MovedDown") and child.Position.Y.Scale == 0 and child.Position.Y.Offset >= 30 then
			child:SetAttribute("MovedDown", true)
			child.Position += UDim2.fromOffset(0, shift)
			if child.Size.Y.Scale > 0 then
				child.Size -= UDim2.fromOffset(0, shift)
			end
		end
	end
	for _, child in panel:GetChildren() do
		moveDown(child)
	end
	panel.ChildAdded:Connect(function(child)
		task.defer(moveDown, child)
	end)
	local color = opts.color or Color3.fromRGB(255, 160, 50)
	local header = new("Frame", { Name = "Header", Size = UDim2.new(1, 0, 0, HEADER), ZIndex = 0, Parent = panel }, { rounded(UDim.new(0, 18)) })
	gloss(header, color)
	-- squares off the bottom of the title bar
	new("Frame", { Name = "HeaderBottom", Position = UDim2.new(0, 0, 1, -18), Size = UDim2.new(1, 0, 0, 18), BackgroundColor3 = shade(color, -0.25), BorderSizePixel = 0, ZIndex = 0, Parent = header })
	new("Frame", { Name = "HeaderLine", Position = UDim2.fromOffset(0, HEADER), Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = DARK, BorderSizePixel = 0, ZIndex = 0, Parent = panel })
	if opts.icon then
		text({ Name = "WindowIcon", Position = UDim2.fromOffset(-18, -22), Size = UDim2.fromOffset(70, 70), Text = opts.icon, Rotation = -10, ZIndex = 4, Parent = panel })
	end
	if opts.title then
		local title = opts.title
		title.AnchorPoint = Vector2.zero
		title.Position = UDim2.fromOffset(opts.icon and 56 or 18, 8)
		title.Size = UDim2.new(1, -(opts.icon and 56 or 18) - 70, 0, HEADER - 14)
		title.TextColor3 = WHITE
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.ZIndex = 2
		strokeText(title, 3.5)
	end
	if opts.close then
		local close = opts.close
		close.AnchorPoint = Vector2.new(1, 0)
		close.Position = UDim2.new(1, -9, 0, 8)
		close.Size = UDim2.fromOffset(42, 42)
		close.Text = "X"
		close.TextColor3 = WHITE
		close.ZIndex = 3
		for _, child in close:GetChildren() do
			if child:IsA("UIStroke") then
				child.Thickness = 3
			elseif child:IsA("UICorner") then
				child.CornerRadius = UDim.new(0, 10)
			end
		end
		gloss(close, Color3.fromRGB(230, 55, 55))
		strokeText(close)
	end
	return header
end

-- Pill-shaped tab buttons: the picked one is bright blue, the rest dark grey
local function setTab(button, selected)
	gloss(button, selected and Color3.fromRGB(60, 170, 255) or Color3.fromRGB(70, 72, 88))
end

-- Makes every button in a screen look glossy, now and whenever new ones show up
local function polish(target)
	if target:IsA("TextButton") and target.BackgroundTransparency < 0.9 and not target:FindFirstChild("Gloss") and target.BackgroundColor3 ~= WHITE then
		gloss(target, target.BackgroundColor3)
		strokeText(target)
		local stroke = target:FindFirstChildOfClass("UIStroke")
		if stroke and stroke.Thickness < 3 then
			stroke.Thickness = 3
		end
	elseif target:IsA("TextLabel") and target.BackgroundTransparency >= 0.99 then
		local stroke = target:FindFirstChildOfClass("UIStroke")
		if stroke and stroke.ApplyStrokeMode == Enum.ApplyStrokeMode.Contextual and stroke.Thickness < 2.5 then
			stroke.Thickness = 2.5
		end
	end
end
local function autoPolish(gui)
	for _, child in gui:GetDescendants() do
		polish(child)
	end
	gui.DescendantAdded:Connect(function(child)
		task.defer(polish, child) -- after its properties are set
	end)
end

-- The signs and name tags in the world (rollers, plots, stations) get the same thick outlined text
local function polishWorldLabel(label)
	if not label:IsA("TextLabel") then
		return
	end
	local container = label:FindFirstAncestorWhichIsA("SurfaceGui") or label:FindFirstAncestorWhichIsA("BillboardGui")
	if not container or label:FindFirstChild("WorldStroke") then
		return
	end
	label.Font = FONT
	label.TextStrokeTransparency = 1
	new("UIStroke", { Name = "WorldStroke", Color = DARK, Thickness = container:IsA("SurfaceGui") and 4 or 2.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, Parent = label })
end
local function polishWorld()
	for _, child in workspace:GetDescendants() do
		polishWorldLabel(child)
	end
	workspace.DescendantAdded:Connect(function(child)
		if child:IsA("TextLabel") then
			task.defer(polishWorldLabel, child)
		end
	end)
end

UIKit.BODY = BODY
UIKit.shade = shade
UIKit.gloss = gloss
UIKit.setColor = setColor
UIKit.strokeText = strokeText
UIKit.badge = badge
UIKit.ribbon = ribbon
UIKit.dockButton = dockButton
UIKit.rockIcon = rockIcon
UIKit.coinIcon = coinIcon
UIKit.skinPanel = skinPanel
UIKit.setTab = setTab
UIKit.autoPolish = autoPolish
UIKit.polishWorld = polishWorld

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
