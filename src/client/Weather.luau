-- Shows the weather on your screen. The server picks it (server/Weather.luau) and sets
-- workspace's "Weather" attribute.
--  * Rain: gray clouds roll in, the sky dims, rain pours down and splashes on the ground.
--  * Snow: soft white clouds, a pale sky and lots of drifting snowflakes.
--  * Thunderstorm: dark storm clouds, a really dark sky, heavy slanted rain, wind,
--    and lightning bolts that light up everything and shake the camera.
--  * Starfall: a purple sky with shooting stars streaking across it and sparkles falling.
-- Sounds play if you add audio IDs to Config.WeatherSounds.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local WeatherClient = {}

local player = Players.LocalPlayer
local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local SOFT = "rbxasset://textures/particles/smoke_main.dds"
local DROP = "rbxasset://textures/whiteCircle.png" -- a solid dot, stretched into a raindrop streak
local FADE = TweenInfo.new(4, Enum.EasingStyle.Sine)

-- How each weather tints the screen, and how its clouds look
local LOOKS = {
	None = { tint = { Brightness = 0, Contrast = 0, Saturation = 0, TintColor = Color3.new(1, 1, 1) }, clouds = nil },
	Rain = {
		tint = { Brightness = -0.14, Contrast = 0.05, Saturation = -0.3, TintColor = Color3.fromRGB(195, 208, 240) },
		clouds = { color = Color3.fromRGB(150, 155, 170), transparency = 0.1 },
	},
	Snow = {
		tint = { Brightness = 0.04, Contrast = -0.05, Saturation = -0.2, TintColor = Color3.fromRGB(230, 240, 255) },
		clouds = { color = Color3.fromRGB(235, 238, 245), transparency = 0.15 },
	},
	Thunderstorm = {
		tint = { Brightness = -0.28, Contrast = 0.12, Saturation = -0.5, TintColor = Color3.fromRGB(165, 175, 215) },
		clouds = { color = Color3.fromRGB(55, 58, 72), transparency = 0 },
	},
	Starfall = {
		tint = { Brightness = -0.08, Contrast = 0.08, Saturation = 0.15, TintColor = Color3.fromRGB(215, 190, 255) },
		clouds = nil,
	},
}

local function makeEmitter(holder, props)
	local emitter = Instance.new("ParticleEmitter")
	emitter.EmissionDirection = Enum.NormalId.Bottom
	emitter.Enabled = false
	for key, value in props do
		emitter[key] = value
	end
	emitter.Parent = holder
	return emitter
end

local function invisiblePart(name, size)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = size
	p.Parent = workspace
	return p
end

local function makeSound(id, volume)
	if not id or id == 0 then
		return nil
	end
	local sound = Instance.new("Sound")
	sound.SoundId = "rbxassetid://" .. id
	sound.Volume = volume
	sound.Parent = workspace
	return sound
end

function WeatherClient.Start()
	local tint = Instance.new("ColorCorrectionEffect")
	tint.Name = "WeatherTint"
	tint.Parent = Lighting

	-- Sheets that follow the camera: one above (rain/snow falls from it), one at your feet (splashes)
	local sky = invisiblePart("WeatherSky", Vector3.new(180, 1, 180))
	local near = invisiblePart("WeatherNear", Vector3.new(60, 1, 60)) -- extra-thick rain right around you
	local ground = invisiblePart("WeatherGround", Vector3.new(70, 1, 70))

	local rainProps = {
		Texture = DROP,
		Color = ColorSequence.new(Color3.fromRGB(205, 225, 255)),
		Size = NumberSequence.new(0.18),
		Squash = NumberSequence.new(3), -- long thin streaks
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.08, 0.15),
			NumberSequenceKeypoint.new(1, 0.15),
		}),
		Lifetime = NumberRange.new(0.75),
		Speed = NumberRange.new(80, 90),
		Rate = 1500,
		LightEmission = 0.35,
		LightInfluence = 0, -- stays visible even when the sky is dark
	}
	local nearRainProps = table.clone(rainProps)
	nearRainProps.Lifetime = NumberRange.new(0.45)
	nearRainProps.Rate = 1400
	local stormProps = table.clone(rainProps)
	stormProps.Color = ColorSequence.new(Color3.fromRGB(185, 200, 240))
	stormProps.Size = NumberSequence.new(0.22)
	stormProps.Speed = NumberRange.new(105, 120)
	stormProps.Lifetime = NumberRange.new(0.55)
	stormProps.Rate = 2600
	stormProps.Acceleration = Vector3.new(60, 0, 25) -- wind blows the rain sideways
	local nearStormProps = table.clone(stormProps)
	nearStormProps.Lifetime = NumberRange.new(0.35)
	nearStormProps.Rate = 2000

	local splashProps = {
		Texture = SPARKLE,
		Color = ColorSequence.new(Color3.fromRGB(200, 220, 255)),
		Size = NumberSequence.new(0.45, 0),
		Transparency = NumberSequence.new(0.3, 1),
		Lifetime = NumberRange.new(0.2, 0.35),
		Speed = NumberRange.new(4, 7),
		SpreadAngle = Vector2.new(60, 60),
		EmissionDirection = Enum.NormalId.Top,
		Rate = 450,
		LightInfluence = 0,
	}

	local emitters = {
		Rain = { makeEmitter(sky, rainProps), makeEmitter(near, nearRainProps), makeEmitter(ground, splashProps) },
		Thunderstorm = {
			makeEmitter(sky, stormProps),
			makeEmitter(near, nearStormProps),
			makeEmitter(ground, splashProps),
			makeEmitter(ground, splashProps),
		},
		Snow = {
			makeEmitter(sky, {
				Texture = SPARKLE,
				Color = ColorSequence.new(Color3.new(1, 1, 1)),
				Size = NumberSequence.new(0.45),
				Lifetime = NumberRange.new(7, 9),
				Speed = NumberRange.new(5, 8),
				SpreadAngle = Vector2.new(25, 25),
				Acceleration = Vector3.new(2, 0, 1),
				RotSpeed = NumberRange.new(-60, 60),
				Rate = 650,
				LightEmission = 0.5,
			}),
			-- big fluffy flakes closer to you
			makeEmitter(sky, {
				Texture = SOFT,
				Color = ColorSequence.new(Color3.new(1, 1, 1)),
				Size = NumberSequence.new(0.7),
				Transparency = NumberSequence.new(0.2),
				Lifetime = NumberRange.new(8, 10),
				Speed = NumberRange.new(4, 6),
				SpreadAngle = Vector2.new(35, 35),
				Acceleration = Vector3.new(-1.5, 0, 1.5),
				Rate = 120,
			}),
		},
		Starfall = {
			makeEmitter(sky, {
				Texture = SPARKLE,
				Color = ColorSequence.new(Color3.fromRGB(255, 225, 130), Color3.fromRGB(190, 140, 255)),
				Size = NumberSequence.new(1.3, 0),
				Squash = NumberSequence.new(1.5),
				Orientation = Enum.ParticleOrientation.VelocityParallel,
				Lifetime = NumberRange.new(2, 2.5),
				Speed = NumberRange.new(22, 28),
				SpreadAngle = Vector2.new(30, 30),
				Rate = 120,
				LightEmission = 1,
			}),
		},
	}

	-- A layer of puffy clouds over your head (only shown in rain, snow and storms)
	local cloudFolder = Instance.new("Folder")
	cloudFolder.Name = "WeatherClouds"
	cloudFolder.Parent = workspace
	local clouds = {}
	local random = Random.new(11)
	for _ = 1, 45 do
		local cloud = Instance.new("Part")
		cloud.Name = "StormCloud"
		cloud.Shape = Enum.PartType.Ball
		cloud.Anchored = true
		cloud.CanCollide = false
		cloud.CanQuery = false
		cloud.CanTouch = false
		cloud.CastShadow = false
		cloud.Material = Enum.Material.SmoothPlastic
		cloud.Transparency = 1
		cloud.Size = Vector3.one * random:NextNumber(55, 95)
		cloud.Parent = cloudFolder
		table.insert(clouds, { part = cloud, offset = Vector3.new(random:NextNumber(-320, 320), random:NextNumber(0, 18), random:NextNumber(-320, 320)) })
	end

	local sounds = Config.WeatherSounds or {}
	local rainSound = makeSound(sounds.Rain, 0.5)
	local windSound = makeSound(sounds.Wind, 0.35)
	local thunderSound = makeSound(sounds.Thunder, 0.9)
	for _, sound in { rainSound, windSound } do
		sound.Looped = true
	end

	local active = ""

	local function apply()
		active = workspace:GetAttribute("Weather") or ""
		for name, list in emitters do
			for _, emitter in list do
				emitter.Enabled = name == active
			end
		end
		local look = LOOKS[active] or LOOKS.None
		TweenService:Create(tint, FADE, look.tint):Play()
		for _, cloud in clouds do
			if look.clouds then
				cloud.part.Color = look.clouds.color
				TweenService:Create(cloud.part, FADE, { Transparency = look.clouds.transparency }):Play()
			else
				TweenService:Create(cloud.part, FADE, { Transparency = 1 }):Play()
			end
		end
		if rainSound then
			if active == "Rain" or active == "Thunderstorm" then
				rainSound:Play()
			else
				rainSound:Stop()
			end
		end
		if windSound then
			if active == "Thunderstorm" or active == "Snow" then
				windSound:Play()
			else
				windSound:Stop()
			end
		end
	end
	workspace:GetAttributeChangedSignal("Weather"):Connect(apply)
	apply()

	local groundParams = RaycastParams.new()
	groundParams.FilterType = Enum.RaycastFilterType.Include
	groundParams.FilterDescendantsInstances = { workspace.Terrain }
	task.spawn(function()
		local grass = workspace:WaitForChild("GrassGround", 30) -- the studded grass on top of the terrain
		if grass then
			groundParams.FilterDescendantsInstances = { workspace.Terrain, grass }
		end
	end)

	-- Everything follows the camera; the clouds slowly drift with the wind
	RunService.RenderStepped:Connect(function()
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local position = camera.CFrame.Position
		sky.CFrame = CFrame.new(position + Vector3.new(0, 45, 0))
		-- the close-up rain falls from just above the camera, a little ahead of where you're looking
		local look = camera.CFrame.LookVector
		near.CFrame = CFrame.new(position + Vector3.new(look.X * 12, 26, look.Z * 12))
		-- splashes go on the actual ground under you (hills too)
		if active == "Rain" or active == "Thunderstorm" then
			local hit = workspace:Raycast(position + Vector3.new(0, 50, 0), Vector3.new(0, -400, 0), groundParams)
			ground.CFrame = CFrame.new(position.X, hit and hit.Position.Y + 0.6 or 0.6, position.Z)
		end
		local drift = os.clock() * (active == "Thunderstorm" and 14 or 5)
		for _, cloud in clouds do
			local o = cloud.offset
			local x = (o.X + drift + 320) % 640 - 320
			cloud.part.CFrame = CFrame.new(position.X + x, 105 + o.Y, position.Z + o.Z)
		end
	end)

	---------------------------------------------------------------- Lightning
	local function shakeCamera(strength)
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not humanoid then
			return
		end
		for i = 1, 8 do
			local fade = 1 - i / 8
			humanoid.CameraOffset = Vector3.new(math.random(-10, 10) / 10, math.random(-10, 10) / 10, 0) * strength * fade
			task.wait(0.03)
		end
		humanoid.CameraOffset = Vector3.zero
	end

	local function boltPart(parent, from, to, thickness)
		local segment = Instance.new("Part")
		segment.Anchored = true
		segment.CanCollide = false
		segment.CanQuery = false
		segment.CanTouch = false
		segment.CastShadow = false
		segment.Material = Enum.Material.Neon
		segment.Color = Color3.fromRGB(225, 230, 255)
		segment.Size = Vector3.new(thickness, thickness, (to - from).Magnitude)
		segment.CFrame = CFrame.lookAt((from + to) / 2, to)
		segment.Parent = parent
	end

	local function strike()
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local angle = math.random() * math.pi * 2
		local distance = math.random(30, 140)
		local base = camera.CFrame.Position + Vector3.new(math.cos(angle) * distance, 0, math.sin(angle) * distance)
		local groundPoint = Vector3.new(base.X, 0, base.Z)

		local bolt = Instance.new("Folder")
		bolt.Name = "Lightning"
		local point = groundPoint + Vector3.new(math.random(-20, 20), 110, math.random(-20, 20))
		while point.Y > 1 do
			local nextPoint = Vector3.new(
				point.X + (groundPoint.X - point.X) * 0.25 + math.random(-7, 7),
				math.max(0, point.Y - math.random(10, 20)),
				point.Z + (groundPoint.Z - point.Z) * 0.25 + math.random(-7, 7)
			)
			boltPart(bolt, point, nextPoint, 1)
			-- little side branches
			if math.random() < 0.35 and point.Y > 25 then
				local branchEnd = nextPoint + Vector3.new(math.random(-14, 14), -math.random(6, 14), math.random(-14, 14))
				boltPart(bolt, nextPoint, branchEnd, 0.45)
			end
			point = nextPoint
		end
		-- a flash of light where it hits, plus sparks
		local hit = invisiblePart("LightningHit", Vector3.one)
		hit.Position = groundPoint + Vector3.new(0, 3, 0)
		hit.Parent = bolt
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(200, 210, 255)
		light.Brightness = 12
		light.Range = 60
		light.Parent = hit
		local sparks = makeEmitter(hit, {
			Texture = SPARKLE,
			Color = ColorSequence.new(Color3.fromRGB(220, 230, 255)),
			Size = NumberSequence.new(1, 0),
			Lifetime = NumberRange.new(0.3, 0.6),
			Speed = NumberRange.new(15, 30),
			SpreadAngle = Vector2.new(80, 80),
			EmissionDirection = Enum.NormalId.Top,
			LightEmission = 1,
		})
		bolt.Parent = workspace
		sparks:Emit(30)

		-- the whole screen flashes white (twice, like real lightning)
		local dark = LOOKS.Thunderstorm.tint.Brightness
		task.spawn(function()
			for _, flash in { 0.7, 0.4 } do
				tint.Brightness = flash
				TweenService:Create(tint, TweenInfo.new(0.12), { Brightness = dark }):Play()
				task.wait(0.15)
			end
		end)
		task.delay(0.3, function()
			for _, part in bolt:GetChildren() do
				if part:IsA("BasePart") and part.Name ~= "LightningHit" then
					part.Transparency = 0.6
				end
			end
		end)
		task.delay(0.45, function()
			bolt:Destroy()
		end)

		-- thunder arrives a moment later; closer strikes shake more
		task.delay(distance / 120, function()
			if thunderSound then
				thunderSound.Volume = 1.2 - distance / 200
				thunderSound:Play()
			end
			shakeCamera(distance < 70 and 1.2 or 0.5)
		end)
	end

	task.spawn(function()
		while true do
			task.wait(math.random(15, 40) / 10) -- a strike every 1.5 to 4 seconds
			if active == "Thunderstorm" then
				strike()
			end
		end
	end)

	---------------------------------------------------------------- Shooting stars
	local function shootingStar()
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local origin = camera.CFrame.Position
		local start = origin + Vector3.new(math.random(-250, 250), math.random(120, 180), math.random(-250, 250))
		local direction = Vector3.new(math.random(-10, 10), -math.random(3, 6), math.random(-10, 10)).Unit
		local star = invisiblePart("ShootingStar", Vector3.one * 2)
		star.Transparency = 0
		star.Shape = Enum.PartType.Ball
		star.Material = Enum.Material.Neon
		star.Color = Color3.fromRGB(255, 235, 170)
		star.Position = start
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, 0.8, 0)
		a0.Parent = star
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, -0.8, 0)
		a1.Parent = star
		local trail = Instance.new("Trail")
		trail.Attachment0 = a0
		trail.Attachment1 = a1
		trail.Lifetime = 0.6
		trail.LightEmission = 1
		trail.FaceCamera = true
		trail.Color = ColorSequence.new(Color3.fromRGB(255, 235, 170), Color3.fromRGB(180, 130, 255))
		trail.Transparency = NumberSequence.new(0, 1)
		trail.WidthScale = NumberSequence.new(1, 0)
		trail.Parent = star
		local tween = TweenService:Create(star, TweenInfo.new(1.4, Enum.EasingStyle.Linear), { Position = start + direction * 260 })
		tween:Play()
		tween.Completed:Connect(function()
			star:Destroy()
		end)
	end

	task.spawn(function()
		while true do
			task.wait(math.random(3, 9) / 10)
			if active == "Starfall" then
				shootingStar()
			end
		end
	end)
end

return WeatherClient
