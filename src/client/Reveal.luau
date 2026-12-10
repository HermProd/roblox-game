-- The big reveal animation for rolls and mutations:
--   1. the screen dims and a mystery rock shakes harder and harder while flicking through rocks
--   2. FLASH: the real rock pops out with spinning light rays in its rarity color
--   3. rare pulls (Legendary, Mythic, big mutations) get a big title, confetti and a screen shake
-- Pricier rollers (tier 1-4) get fancier reveals:
--   Shiny: colored backdrop, twinkling sparkles, a shockwave ring
--   Crystal: + longer suspense, crystal shards flying in, shaking, 2 shockwaves
--   Cosmic: + starfield, swirling galaxy, color flashes, 3 shockwaves and confetti every time
-- "Roll x3" shows all three rocks at once (the best one in the middle).
-- Pet Rollers use the same reveal with pets (pass petRoller): dark pet silhouettes flick by
-- during the suspense, then the real pet pops out in color.
-- While a reveal is playing, the Rock Roller / Mutation Station prompts are switched off.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RockData = require(Shared:WaitForChild("RockData"))
local Config = require(Shared:WaitForChild("Config"))
local PetData = require(Shared:WaitForChild("PetData"))
local UIKit = require(script.Parent.UIKit)
local PetView = require(script.Parent.PetView)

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
	-- colored backdrop for fancier rollers (a soft glow from the middle)
	local backdrop = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0, Parent = gui }, {
		new("UIGradient", {
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 0.6) }),
		}),
	})
	-- starfield (Cosmic Roller)
	local stars = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, Parent = gui })
	for _ = 1, 90 do
		local size = math.random(2, 5)
		new("Frame", {
			Name = "Star",
			Position = UDim2.fromScale(math.random(), math.random()),
			Size = UDim2.fromOffset(size, size),
			BackgroundColor3 = WHITE,
			BorderSizePixel = 0,
			Parent = stars,
		}, { rounded(UDim.new(0.5, 0)) })
	end
	-- effects that fly around (sparkles, crystal shards, shockwaves)
	local effects = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = gui })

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

	-- swirling galaxy arms behind everything (Cosmic Roller)
	local galaxy = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 200),
		Size = UDim2.fromOffset(0, 0),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = stage,
	})
	for i = 1, 6 do
		new("Frame", {
			Name = "Arm",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(70, 1100),
			Rotation = (i / 6) * 180,
			BackgroundColor3 = WHITE,
			BorderSizePixel = 0,
			Parent = galaxy,
		}, {
			new("UIGradient", {
				Rotation = 90,
				Color = ColorSequence.new(Color3.fromRGB(255, 120, 220), Color3.fromRGB(110, 140, 255)),
				Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.45), NumberSequenceKeypoint.new(1, 1) }),
			}),
		})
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

	-- the two extra rocks from a "Roll x3", left and right of the main one
	local sides = {}
	for _, x in { -0.3, 1.3 } do
		local holder = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(x, 0, 0, 140), Size = UDim2.fromOffset(170, 230), BackgroundTransparency = 1, Visible = false, Parent = stage })
		local sideGlow = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 60), Size = UDim2.fromOffset(150, 150), BackgroundColor3 = WHITE, BackgroundTransparency = 1, Parent = holder }, { rounded(UDim.new(0.5, 0)) })
		local sideFace = UIKit.rockFace(100, holder)
		sideFace.AnchorPoint = Vector2.new(0.5, 0.5)
		sideFace.Position = UDim2.new(0.5, 0, 0, 60)
		local sideScale = new("UIScale", { Parent = sideFace })
		local sideName = text({ Position = UDim2.fromOffset(0, 120), Size = UDim2.new(1, 0, 0, 30), Text = "", Parent = holder })
		local sideRarity = text({ Position = UDim2.fromOffset(0, 150), Size = UDim2.new(1, 0, 0, 22), Text = "", Parent = holder })
		local sideIncome = text({ Position = UDim2.fromOffset(0, 172), Size = UDim2.new(1, 0, 0, 20), Text = "", TextColor3 = GOLD, Parent = holder })
		table.insert(sides, { holder = holder, glow = sideGlow, face = sideFace, scale = sideScale, name = sideName, rarity = sideRarity, income = sideIncome })
	end

	local confetti = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = gui })
	local flash = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, Parent = gui })

	-- spin the rays slowly whenever they're showing; the galaxy swirls the other way; stars twinkle
	RunService.RenderStepped:Connect(function(dt)
		if rays.Visible then
			for _, ray in rays:GetChildren() do
				ray.Rotation += dt * 25
			end
		end
		if galaxy.Visible then
			galaxy.Rotation -= dt * 40
		end
		if stars.Visible then
			local t = os.clock()
			for i, star in stars:GetChildren() do
				star.BackgroundTransparency = 0.3 + math.sin(t * 3 + i) * 0.3
			end
		end
	end)

	return {
		gui = gui,
		dim = dim,
		backdrop = backdrop,
		stars = stars,
		effects = effects,
		galaxy = galaxy,
		sides = sides,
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
	local pet = PetData.ById[key]
	if pet then
		return PetData.GetRarity(key).Color
	end
	local _, mutation = RockData.Parse(key)
	local rarity = RockData.GetRarity(key)
	return mutation and mutation.Color or rarity.Color
end

---------------------------------------------------------------- Rocks or pets
-- The reveal shows either rock faces or pet pictures in the same spots. For pets, the rock
-- face's bits are hidden and a pet picture sits inside it, so all the shaking, spinning and
-- popping still applies.

local function setPetMode(face, on)
	for _, child in face:GetChildren() do
		if child:IsA("Frame") and child.Name ~= "PetSlot" then
			child.Visible = not on
		elseif child:IsA("UIStroke") then
			child.Enabled = not on
		elseif child:IsA("UIGradient") and on then
			child:Destroy()
		end
	end
	face.BackgroundTransparency = on and 1 or 0
	local slot = face:FindFirstChild("PetSlot")
	if slot then
		slot.Visible = on
	end
end

-- Shows pet `id` inside a face. silhouette = a dark shape (during the suspense)
local function paintPet(face, id, silhouette)
	local slot = face:FindFirstChild("PetSlot")
	if not slot then
		slot = new("Frame", {
			Name = "PetSlot",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1.6, 1.6), -- pets are a bit bigger than the rock circle
			BackgroundTransparency = 1,
			Parent = face,
		})
	end
	slot.Visible = true
	for _, view in slot:GetChildren() do
		if view:IsA("ViewportFrame") then
			view.Visible = view.Name == id
		end
	end
	local view = slot:FindFirstChild(id) or PetView.Make(id, { Name = id, Size = UDim2.fromScale(1, 1), Parent = slot }, false)
	view.Visible = true
	view.ImageColor3 = silhouette and Color3.fromRGB(25, 20, 40) or WHITE
end

local function paint(face, key, silhouette)
	if PetData.ById[key] then
		paintPet(face, key, silhouette)
	else
		UIKit.paintFace(face, key)
	end
end

local function rarityOf(key)
	return PetData.ById[key] and PetData.GetRarity(key) or RockData.GetRarity(key)
end

local function valueOf(key)
	local pet = PetData.ById[key]
	return pet and pet.Boost or RockData.GetIncome(key)
end

local function nameOf(key)
	local pet = PetData.ById[key]
	return pet and pet.Name or RockData.GetDisplayName(key)
end

-- what it earns: long version under the main one, short under the side ones
local function earnText(key, short)
	if PetData.ById[key] then
		return PetData.BoostText(key) .. (short and " coins" or " coins when equipped")
	end
	return "+" .. UIKit.formatNumber(RockData.GetIncome(key)) .. (short and "/s" or " coins / sec")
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

-- A twinkling sparkle somewhere on screen
local function sparkle(ui, color)
	local size = math.random(10, 22)
	local dot = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.15 + math.random() * 0.7, 0.1 + math.random() * 0.75),
		Size = UDim2.fromOffset(size, size),
		Rotation = 45,
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		Parent = ui.effects,
	})
	local scale = new("UIScale", { Scale = 0, Parent = dot })
	tween(scale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
	task.delay(0.3, function()
		tween(scale, 0.3, { Scale = 0 })
		tween(dot, 0.3, { BackgroundTransparency = 1 })
		task.wait(0.3)
		dot:Destroy()
	end)
end

-- A crystal shard that flies in from the edge of the screen toward the rock
local function shard(ui, color)
	local angle = math.random() * math.pi * 2
	local piece = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5 + math.cos(angle) * 0.6, 0.45 + math.sin(angle) * 0.6),
		Size = UDim2.fromOffset(14, 40),
		Rotation = math.deg(angle) + 90,
		BackgroundColor3 = color,
		BackgroundTransparency = 0.1,
		BorderSizePixel = 0,
		Parent = ui.effects,
	}, { new("UIStroke", { Thickness = 2, Color = WHITE, Transparency = 0.3 }) })
	tween(piece, 0.45, { Position = UDim2.fromScale(0.5, 0.45), BackgroundTransparency = 0.8, Size = UDim2.fromOffset(6, 18) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(0.45, function()
		piece:Destroy()
	end)
end

-- An expanding ring from the middle of the screen
local function shockwave(ui, color, delay)
	task.delay(delay or 0, function()
		local ring = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.45),
			Size = UDim2.fromOffset(80, 80),
			BackgroundTransparency = 1,
			Parent = ui.effects,
		}, { rounded(UDim.new(0.5, 0)), new("UIStroke", { Name = "Stroke", Thickness = 10, Color = color }) })
		tween(ring, 0.7, { Size = UDim2.fromOffset(1100, 1100) })
		tween(ring.Stroke, 0.7, { Transparency = 1, Thickness = 2 })
		task.delay(0.7, function()
			ring:Destroy()
		end)
	end)
end

function Reveal.IsPlaying()
	return playing
end

-- Plays the whole animation and returns when it's finished.
-- `pool` is a list of rock keys to flick through during the suspense part.
-- `keyOrKeys` is one rock key, or a list of them (Roll x3).
-- `tier` is which roller it came from (1-4); fancier rollers get fancier reveals.
-- `petRoller` (1-2) means these are pets from that Pet Roller instead of rocks.
function Reveal.Play(spinTitle, pool, finalTitle, keyOrKeys, tier, petRoller)
	while playing do
		task.wait(0.1) -- one reveal at a time
	end
	playing = true
	setPrompts(false)

	built = built or build()
	local ui = built
	tier = tier or 1
	local keys = type(keyOrKeys) == "table" and table.clone(keyOrKeys) or { keyOrKeys }
	table.sort(keys, function(a, b)
		return valueOf(a) > valueOf(b)
	end)
	local isPet = petRoller ~= nil
	local key = keys[1] -- the best one goes in the middle
	local extras = { keys[2], keys[3] }
	local tierColor = isPet and PetData.Rollers[petRoller].Color or (Config.Rollers[tier] and Config.Rollers[tier].Color or WHITE)
	local shakeTime = SHAKE_TIME + (Config.RevealExtraTime[tier] or 0)
	local mutation = nil
	if not isPet then
		mutation = select(2, RockData.Parse(key))
	end
	local rarity = rarityOf(key)
	local color = colorFor(key)
	setPetMode(ui.face, isPet)
	for _, side in ui.sides do
		setPetMode(side.face, isPet)
	end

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
	paint(ui.face, pool[1], true)
	for i, side in ui.sides do
		side.holder.Visible = extras[i] ~= nil
		side.name.Text, side.rarity.Text, side.income.Text = "", "", ""
		side.glow.BackgroundTransparency = 1
		side.scale.Scale = 0
		if extras[i] then
			tween(side.scale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
		end
	end

	-- fancier rollers: colored backdrop, and for the Cosmic Roller a starfield and galaxy
	ui.backdrop.BackgroundColor3 = tier >= 4 and Color3.fromRGB(25, 15, 60) or tierColor
	ui.stars.Visible = tier >= 4
	ui.galaxy.Visible = tier >= 4
	ui.galaxy.Rotation = 0
	if tier >= 2 then
		tween(ui.backdrop, 0.4, { BackgroundTransparency = tier >= 4 and 0.05 or (tier == 3 and 0.45 or 0.6) })
	end

	tween(ui.dim, 0.25, { BackgroundTransparency = 0.45 })
	tween(ui.faceScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	task.wait(0.3)

	-- 1. Suspense: shake harder and flick faster as time goes on
	local start = os.clock()
	local lastSwap = 0
	local lastEffect = 0
	while true do
		local now = os.clock()
		local progress = (now - start) / shakeTime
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
			paint(ui.face, shown, true)
			ui.glow.BackgroundColor3 = colorFor(shown)
			for i, side in ui.sides do
				if extras[i] then
					paint(side.face, pool[math.random(#pool)], true)
					side.face.Rotation = math.sin(now * 40 + i) * 20 * intensity
				end
			end
		end
		-- tier effects during the suspense
		if tier >= 2 and now - lastEffect > (tier >= 4 and 0.03 or 0.07) then
			lastEffect = now
			sparkle(ui, tier >= 4 and CONFETTI_COLORS[math.random(#CONFETTI_COLORS)] or tierColor:Lerp(WHITE, 0.4))
			if tier >= 3 and math.random() < 0.6 then
				shard(ui, tierColor)
			end
		end
		if tier >= 3 then
			local strength = math.floor(intensity * (tier >= 4 and 10 or 6))
			ui.stage.Position = UDim2.new(0.5, math.random(-strength, strength), 0.48, math.random(-strength, strength))
		end
		RunService.RenderStepped:Wait()
	end
	ui.stage.Position = UDim2.fromScale(0.5, 0.48)

	-- 2. Reveal!
	local bigOrder = isPet and PetData.RarityByName.Legendary.Order or RockData.RarityByName.Legendary.Order
	local isBig = rarity.Order >= bigOrder or (mutation ~= nil and mutation.Multiplier >= 10)
	ui.question.Visible = false
	ui.face.Rotation = 0
	paint(ui.face, key, false)
	ui.glow.BackgroundColor3 = color
	ui.glow.BackgroundTransparency = 0.35
	for _, ray in ui.rays:GetChildren() do
		ray.BackgroundColor3 = color
	end
	ui.rays.Visible = true

	ui.flash.BackgroundColor3 = WHITE
	ui.flash.BackgroundTransparency = 0
	tween(ui.flash, 0.6, { BackgroundTransparency = 1 })
	-- shockwave rings: 1 for Shiny, 2 for Crystal, 3 for Cosmic
	for i = 1, tier - 1 do
		shockwave(ui, i == 1 and color or tierColor, (i - 1) * 0.15)
	end
	if tier >= 4 then
		-- color-cycling flashes
		task.spawn(function()
			for _, flashColor in { Color3.fromRGB(255, 120, 220), Color3.fromRGB(120, 150, 255), Color3.fromRGB(255, 220, 120) } do
				task.wait(0.18)
				ui.flash.BackgroundColor3 = flashColor
				ui.flash.BackgroundTransparency = 0.45
				tween(ui.flash, 0.25, { BackgroundTransparency = 1 })
			end
		end)
	end
	-- the extra rocks from Roll x3 pop out at the same time
	for i, side in ui.sides do
		local extra = extras[i]
		if extra then
			local extraRarity = rarityOf(extra)
			local extraMutation = nil
			if not isPet then
				extraMutation = select(2, RockData.Parse(extra))
			end
			side.face.Rotation = 0
			paint(side.face, extra, false)
			side.glow.BackgroundColor3 = colorFor(extra)
			side.glow.BackgroundTransparency = 0.45
			side.scale.Scale = 0.3
			tween(side.scale, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)
			side.name.Text = nameOf(extra)
			side.name.TextColor3 = extraMutation and extraMutation.Color or WHITE
			side.rarity.Text = extraRarity.Name:upper()
			side.rarity.TextColor3 = extraRarity.Color
			side.income.Text = earnText(extra, true)
		end
	end
	ui.faceScale.Scale = 0.3
	tween(ui.faceScale, 0.5, { Scale = 1.1 }, Enum.EasingStyle.Back)

	ui.title.Text = finalTitle
	ui.title.TextColor3 = mutation and mutation.Color or WHITE
	ui.nameLabel.Text = nameOf(key)
	ui.nameLabel.TextColor3 = mutation and mutation.Color or WHITE
	ui.nameScale.Scale = 0.5
	tween(ui.nameScale, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
	ui.rarityLabel.Text = rarity.Name:upper()
	ui.rarityLabel.TextColor3 = rarity.Color
	ui.incomeLabel.Text = earnText(key, false)

	if tier >= 4 and not isBig then
		burstConfetti(ui) -- the Cosmic Roller always gets confetti
		task.spawn(shakeStage, ui, 0.4, 10)
	end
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
	tween(ui.backdrop, 0.25, { BackgroundTransparency = 1 })
	tween(ui.faceScale, 0.25, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	for _, side in ui.sides do
		tween(side.scale, 0.25, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	end
	task.wait(0.25)
	ui.gui.Enabled = false
	ui.rays.Visible = false
	ui.stars.Visible = false
	ui.galaxy.Visible = false
	for _, side in ui.sides do
		side.holder.Visible = false
	end

	playing = false
	setPrompts(true)
end

return Reveal
