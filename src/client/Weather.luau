-- Shows the weather on your screen: rain, snow, thunderstorms (with lightning) and starfall.
-- The server picks the weather (server/Weather.luau) and sets workspace's "Weather" attribute.
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local WeatherClient = {}

local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local SOFT = "rbxasset://textures/particles/smoke_main.dds"

-- How the sky is tinted for each weather
local TINTS = {
	None = { Brightness = 0, Contrast = 0, Saturation = 0, TintColor = Color3.new(1, 1, 1) },
	Rain = { Brightness = -0.05, Contrast = 0, Saturation = -0.15, TintColor = Color3.fromRGB(225, 235, 255) },
	Snow = { Brightness = 0.03, Contrast = 0, Saturation = -0.1, TintColor = Color3.fromRGB(235, 245, 255) },
	Thunderstorm = { Brightness = -0.12, Contrast = 0.05, Saturation = -0.3, TintColor = Color3.fromRGB(200, 205, 235) },
	Starfall = { Brightness = 0, Contrast = 0.05, Saturation = 0.1, TintColor = Color3.fromRGB(240, 225, 255) },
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

function WeatherClient.Start()
	local tint = Instance.new("ColorCorrectionEffect")
	tint.Name = "WeatherTint"
	tint.Parent = Lighting

	-- An invisible sheet above your head that the rain/snow falls from. It follows the camera.
	local holder = Instance.new("Part")
	holder.Name = "WeatherSky"
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanQuery = false
	holder.CanTouch = false
	holder.Transparency = 1
	holder.Size = Vector3.new(160, 1, 160)
	holder.Parent = workspace

	local emitters = {
		Rain = {
			makeEmitter(holder, {
				Texture = SOFT,
				Color = ColorSequence.new(Color3.fromRGB(190, 215, 255)),
				Size = NumberSequence.new(0.18),
				Squash = NumberSequence.new(2.5), -- long thin streaks
				Orientation = Enum.ParticleOrientation.VelocityParallel,
				Transparency = NumberSequence.new(0.35),
				Lifetime = NumberRange.new(0.8),
				Speed = NumberRange.new(70, 80),
				Rate = 700,
				LightEmission = 0.2,
			}),
		},
		Snow = {
			makeEmitter(holder, {
				Texture = SPARKLE,
				Color = ColorSequence.new(Color3.new(1, 1, 1)),
				Size = NumberSequence.new(0.35),
				Lifetime = NumberRange.new(7, 8),
				Speed = NumberRange.new(5, 7),
				SpreadAngle = Vector2.new(25, 25),
				Acceleration = Vector3.new(1.5, 0, 0.8),
				RotSpeed = NumberRange.new(-60, 60),
				Rate = 300,
				LightEmission = 0.4,
			}),
		},
		Thunderstorm = {
			makeEmitter(holder, {
				Texture = SOFT,
				Color = ColorSequence.new(Color3.fromRGB(170, 190, 230)),
				Size = NumberSequence.new(0.2),
				Squash = NumberSequence.new(2.8),
				Orientation = Enum.ParticleOrientation.VelocityParallel,
				Transparency = NumberSequence.new(0.3),
				Lifetime = NumberRange.new(0.6),
				Speed = NumberRange.new(95, 110),
				SpreadAngle = Vector2.new(8, 8),
				Rate = 1100,
			}),
		},
		Starfall = {
			makeEmitter(holder, {
				Texture = SPARKLE,
				Color = ColorSequence.new(Color3.fromRGB(255, 225, 130), Color3.fromRGB(190, 140, 255)),
				Size = NumberSequence.new(1.2, 0),
				Squash = NumberSequence.new(1.5),
				Orientation = Enum.ParticleOrientation.VelocityParallel,
				Lifetime = NumberRange.new(2, 2.5),
				Speed = NumberRange.new(22, 28),
				SpreadAngle = Vector2.new(30, 30),
				Rate = 45,
				LightEmission = 1,
			}),
		},
	}

	local active = ""

	local function apply()
		active = workspace:GetAttribute("Weather") or ""
		for name, list in emitters do
			for _, emitter in list do
				emitter.Enabled = name == active
			end
		end
		local goal = TINTS[active] or TINTS.None
		TweenService:Create(tint, TweenInfo.new(4), goal):Play()
	end
	workspace:GetAttributeChangedSignal("Weather"):Connect(apply)
	apply()

	RunService.RenderStepped:Connect(function()
		local camera = workspace.CurrentCamera
		if camera then
			holder.CFrame = CFrame.new(camera.CFrame.Position + Vector3.new(0, 45, 0))
		end
	end)

	-- Lightning: a bright flash and a jagged bolt somewhere nearby
	local function strike()
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local flash = TINTS.Thunderstorm
		tint.Brightness = 0.5
		TweenService:Create(tint, TweenInfo.new(0.35), { Brightness = flash.Brightness }):Play()

		local angle = math.random() * math.pi * 2
		local distance = math.random(60, 160)
		local ground = camera.CFrame.Position + Vector3.new(math.cos(angle) * distance, 0, math.sin(angle) * distance)
		ground = Vector3.new(ground.X, 0, ground.Z)
		local point = ground + Vector3.new(0, 180, 0)
		local bolt = Instance.new("Folder")
		bolt.Name = "Lightning"
		while point.Y > ground.Y + 1 do
			local nextPoint = Vector3.new(ground.X + math.random(-8, 8), math.max(ground.Y, point.Y - math.random(15, 30)), ground.Z + math.random(-8, 8))
			local length = (nextPoint - point).Magnitude
			local segment = Instance.new("Part")
			segment.Anchored = true
			segment.CanCollide = false
			segment.CanQuery = false
			segment.CanTouch = false
			segment.CastShadow = false
			segment.Material = Enum.Material.Neon
			segment.Color = Color3.fromRGB(230, 235, 255)
			segment.Size = Vector3.new(0.8, 0.8, length)
			segment.CFrame = CFrame.lookAt((point + nextPoint) / 2, nextPoint)
			segment.Parent = bolt
			point = nextPoint
		end
		bolt.Parent = workspace
		task.delay(0.25, function()
			bolt:Destroy()
		end)
	end

	task.spawn(function()
		while true do
			task.wait(math.random(40, 90) / 10)
			if active == "Thunderstorm" then
				strike()
			end
		end
	end)
end

return WeatherClient
