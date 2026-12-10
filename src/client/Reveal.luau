-- The big reveal animation for rolls and mutations:
--   1. the screen dims and a mystery rock shakes harder and harder while flicking through rocks
--   2. FLASH: the real rock pops out with spinning light rays in its rarity color
--   3. rare pulls (Legendary, Mythic, Rainbow) get a big title, confetti and a screen shake
-- While a reveal is playing, the Rock Roller / Mutation Station prompts are switched off.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RockData = require(Shared:WaitForChild("RockData"))
local Config = require(Shared:WaitForChild("Config"))
local UIKit = require(script.Parent.UIKit)

local new, rounded, text = UIKit.new, UIKit.rounded, UIKit.text
local WHITE, GOLD = UIKit.WHITE, UIKit.GOLD

local Reveal = {}

local SHAKE_TIME = Config.RevealShakeTime -- how long the suspense part lasts
local HOLD_TIME = 1.7 -- how long the result stays on screen
local RAY_COUNT = 12

local playing = false
local built = nil -- the UI, made the first time it's needed

local function tween(object, seconds, props, style, direction)
	local t = TweenService:Create(object, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out), props)
	t:Play()
	return t
end

local function build()
	local gui = new("ScreenGui", {
		Name = "Reveal",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 10,
		Enabled = false,
		Parent = Players.LocalPlayer:WaitForChild("PlayerGui"),
	})

	local dim = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, Parent = gui })

	-- everything in the middle sits in this frame, so we can shake it
	local stage = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.48),
		Size = UDim2.fromOffset(400, 460),
		BackgroundTransparency = 1,
		Parent = gui,
	})

	-- light rays: long thin bars crossing in the middle, fading toward the ends
	local rays = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 200),
		Size = UDim2.fromOffset(0, 0),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = stage,
	})
	local rayFade = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0.35),
		NumberSequenceKeypoint.new(1, 1),
	})
	for i = 1, RAY_COUNT do
		new("Frame", {
			Name = "Ray",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(i % 2 == 0 and 22 or 40, 820),
			Rotation = (i / RAY_COUNT) * 180,
			BackgroundColor3 = WHITE,
			BorderSizePixel = 0,
			Parent = rays,
		}, { new("UIGradient", { Rotation = 90, Transparency = rayFade }) })
	end

	local glow = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 200),
		Size = UDim2.fromOffset(230, 230),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 1,
		Parent = stage,
	}, { rounded(UDim.new(0.5, 0)) })

	local face = UIKit.rockFace(150, stage)
	face.AnchorPoint = Vector2.new(0.5, 0.5)
	face.Position = UDim2.new(0.5, 0, 0, 200)
	local faceScale = new("UIScale", { Parent = face })
	local question = text({ Size = UDim2.fromScale(1, 1), Text = "?", TextColor3 = WHITE, Visible = false, Parent = face })
	question.ZIndex = 3

	local title = text({ Position = UDim2.fromOffset(0, 40), Size = UDim2.new(1, 0, 0, 48), Text = "", Parent = stage })
	local bigTitle = text({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.06), Size = UDim2.new(1.4, 0, 0, 70), Text = "", Visible = false, Parent = stage })
	local bigScale = new("UIScale", { Parent = bigTitle })
	local nameLabel = text({ Position = UDim2.fromOffset(0, 300), Size = UDim2.new(1, 0, 0, 44), Text = "", Parent = stage })
	local nameScale = new("UIScale", { Parent = nameLabel })
	local rarityLabel = text({ Position = UDim2.fromOffset(0, 346), Size = UDim2.new(1, 0, 0, 30), Text = "", Parent = stage })
	local incomeLabel = text({ Position = UDim2.fromOffset(0, 378), Size = UDim2.new(1, 0, 0, 26), Text = "", TextColor3 = GOLD, Parent = stage })

	local confetti = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = gui })
	local flash = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, Parent = gui })

	-- spin the rays slowly whenever they're showing
	RunService.RenderStepped:Connect(function(dt)
		if rays.Visible then
			for _, ray in rays:GetChildren() do
				ray.Rotation += dt * 25
			end
		end
	end)

	return {
		gui = gui,
		dim = dim,
		stage = stage,
		rays = rays,
		glow = glow,
		face = face,
		faceScale = faceScale,
		question = question,
		title = title,
		bigTitle = bigTitle,
		bigScale = bigScale,
		nameLabel = nameLabel,
		nameScale = nameScale,
		rarityLabel = rarityLabel,
		incomeLabel = incomeLabel,
		confetti = confetti,
		flash = flash,
	}
end

local function colorFor(key)
	local _, mutation = RockData.Parse(key)
	local rarity = RockData.GetRarity(key)
	return mutation and mutation.Color or rarity.Color
end

local function setPrompts(enabled)
	for _, prompt in CollectionService:GetTagged("RollPrompt") do
		prompt.Enabled = enabled
	end
end

local CONFETTI_COLORS = {
	Color3.fromRGB(255, 90, 120),
	Color3.fromRGB(255, 210, 70),
	Color3.fromRGB(100, 230, 120),
	Color3.fromRGB(90, 170, 255),
	Color3.fromRGB(210, 120, 255),
	WHITE,
}

local function burstConfetti(ui)
	for _ = 1, 60 do
		local piece = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.45),
			Size = UDim2.fromOffset(math.random(8, 14), math.random(14, 22)),
			Rotation = math.random(0, 360),
			BackgroundColor3 = CONFETTI_COLORS[math.random(#CONFETTI_COLORS)],
			BorderSizePixel = 0,
			Parent = ui.confetti,
		})
		local angle = math.random() * math.pi * 2
		local distance = 0.3 + math.random() * 0.5
		local target = UDim2.fromScale(0.5 + math.cos(angle) * distance, 0.45 + math.sin(angle) * distance + 0.25)
		local seconds = 1.2 + math.random() * 0.8
		tween(piece, seconds, { Position = target, Rotation = piece.Rotation + math.random(-400, 400), BackgroundTransparency = 1 })
		task.delay(seconds, function()
			piece:Destroy()
		end)
	end
end

local function shakeStage(ui, seconds, strength)
	local start = os.clock()
	while os.clock() - start < seconds do
		local fade = 1 - (os.clock() - start) / seconds
		ui.stage.Position = UDim2.new(0.5, math.random(-strength, strength) * fade, 0.48, math.random(-strength, strength) * fade)
		RunService.RenderStepped:Wait()
	end
	ui.stage.Position = UDim2.fromScale(0.5, 0.48)
end

function Reveal.IsPlaying()
	return playing
end

-- Plays the whole animation and returns when it's finished.
-- `pool` is a list of rock keys to flick through during the suspense part.
function Reveal.Play(spinTitle, pool, finalTitle, key)
	while playing do
		task.wait(0.1) -- one reveal at a time
	end
	playing = true
	setPrompts(false)

	built = built or build()
	local ui = built
	local _, mutation = RockData.Parse(key)
	local rarity = RockData.GetRarity(key)
	local color = colorFor(key)

	-- reset
	ui.gui.Enabled = true
	ui.rays.Visible = false
	ui.bigTitle.Visible = false
	ui.glow.BackgroundTransparency = 1
	ui.flash.BackgroundTransparency = 1
	ui.nameLabel.Text, ui.rarityLabel.Text, ui.incomeLabel.Text = "", "", ""
	ui.title.Text = spinTitle
	ui.title.TextColor3 = WHITE
	ui.face.Rotation = 0
	ui.faceScale.Scale = 0
	ui.question.Visible = true
	UIKit.paintFace(ui.face, pool[1])

	tween(ui.dim, 0.25, { BackgroundTransparency = 0.45 })
	tween(ui.faceScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	task.wait(0.3)

	-- 1. Suspense: shake harder and flick faster as time goes on
	local start = os.clock()
	local lastSwap = 0
	while true do
		local now = os.clock()
		local progress = (now - start) / SHAKE_TIME
		if progress >= 1 then
			break
		end
		local intensity = progress * progress
		ui.face.Rotation = math.sin(now * 38) * 28 * intensity
		ui.faceScale.Scale = 1 + 0.2 * intensity + math.sin(now * 31) * 0.04 * intensity
		ui.glow.BackgroundTransparency = 1 - 0.55 * progress
		if now - lastSwap > 0.2 - 0.15 * progress then
			lastSwap = now
			local shown = pool[math.random(#pool)]
			UIKit.paintFace(ui.face, shown)
			ui.glow.BackgroundColor3 = colorFor(shown)
		end
		RunService.RenderStepped:Wait()
	end

	-- 2. Reveal!
	local isBig = rarity.Order >= RockData.RarityByName.Legendary.Order or (mutation ~= nil and mutation.Multiplier >= 10)
	ui.question.Visible = false
	ui.face.Rotation = 0
	UIKit.paintFace(ui.face, key)
	ui.glow.BackgroundColor3 = color
	ui.glow.BackgroundTransparency = 0.35
	for _, ray in ui.rays:GetChildren() do
		ray.BackgroundColor3 = color
	end
	ui.rays.Visible = true

	ui.flash.BackgroundTransparency = 0
	tween(ui.flash, 0.6, { BackgroundTransparency = 1 })
	ui.faceScale.Scale = 0.3
	tween(ui.faceScale, 0.5, { Scale = 1.1 }, Enum.EasingStyle.Back)

	ui.title.Text = finalTitle
	ui.title.TextColor3 = mutation and mutation.Color or WHITE
	ui.nameLabel.Text = RockData.GetDisplayName(key)
	ui.nameLabel.TextColor3 = mutation and mutation.Color or WHITE
	ui.nameScale.Scale = 0.5
	tween(ui.nameScale, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
	ui.rarityLabel.Text = rarity.Name:upper()
	ui.rarityLabel.TextColor3 = rarity.Color
	ui.incomeLabel.Text = "+" .. UIKit.formatNumber(RockData.GetIncome(key)) .. " coins / sec"

	if isBig then
		ui.bigTitle.Text = (mutation and mutation.Multiplier >= 10) and (mutation.Name:upper() .. "!!") or (rarity.Name:upper() .. "!!")
		ui.bigTitle.TextColor3 = color
		ui.bigTitle.Visible = true
		ui.bigScale.Scale = 0.2
		tween(ui.bigScale, 0.5, { Scale = 1 }, Enum.EasingStyle.Elastic)
		burstConfetti(ui)
		task.spawn(shakeStage, ui, 0.5, 14)
	end

	-- gentle float while the result is shown
	local holdStart = os.clock()
	while os.clock() - holdStart < HOLD_TIME do
		local t = os.clock() - holdStart
		ui.face.Position = UDim2.new(0.5, 0, 0, 200 + math.sin(t * 3) * 6)
		RunService.RenderStepped:Wait()
	end
	ui.face.Position = UDim2.new(0.5, 0, 0, 200)

	-- 3. Fade away
	tween(ui.dim, 0.25, { BackgroundTransparency = 1 })
	tween(ui.faceScale, 0.25, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	task.wait(0.25)
	ui.gui.Enabled = false
	ui.rays.Visible = false

	playing = false
	setPrompts(true)
end

return Reveal
