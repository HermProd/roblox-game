-- Fades the sky between day and night when the server's night event starts and ends.
-- (The server sets workspace's "Night" attribute in server/Main.server.luau.)
-- At night: the sun sets, stars and the moon come out, glowing things shine brighter,
-- lanterns switch on and the clouds turn moonlit blue.
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)

local DayNight = {}

-- What each thing looks like during the day and at night
local LOOKS = {
	Day = {
		Lighting = {
			Brightness = 3,
			Ambient = Color3.fromRGB(110, 110, 125),
			OutdoorAmbient = Color3.fromRGB(165, 165, 180),
			EnvironmentDiffuseScale = 1,
		},
		Atmosphere = { Density = 0.28, Offset = 0.25, Color = Color3.fromRGB(205, 230, 255), Decay = Color3.fromRGB(130, 160, 210), Glare = 0.2, Haze = 1 },
		ColorCorrectionEffect = { Saturation = 0.25, Contrast = 0.08, Brightness = 0.02, TintColor = Color3.fromRGB(255, 250, 240) },
		BloomEffect = { Intensity = 0.4, Size = 24, Threshold = 1.2 },
		SunRaysEffect = { Intensity = 0.06 },
		Cloud = { Color = Color3.new(1, 1, 1), Transparency = 0.1 },
		Lantern = { Color = Color3.fromRGB(255, 225, 170) },
	},
	Night = {
		Lighting = {
			Brightness = 2,
			Ambient = Color3.fromRGB(70, 75, 120),
			OutdoorAmbient = Color3.fromRGB(95, 105, 160),
			EnvironmentDiffuseScale = 0.6,
		},
		Atmosphere = { Density = 0.3, Offset = 0.2, Color = Color3.fromRGB(60, 70, 130), Decay = Color3.fromRGB(40, 35, 90), Glare = 0, Haze = 0.8 },
		ColorCorrectionEffect = { Saturation = 0.2, Contrast = 0.1, Brightness = 0.04, TintColor = Color3.fromRGB(225, 230, 255) },
		BloomEffect = { Intensity = 0.9, Size = 30, Threshold = 0.9 }, -- glowing pebbles really shine
		SunRaysEffect = { Intensity = 0 },
		Cloud = { Color = Color3.fromRGB(140, 150, 200), Transparency = 0.3 },
		Lantern = { Color = Color3.fromRGB(255, 205, 120) },
	},
}

-- The time of day is tweened through this number so the sun always moves forward.
local clock = Instance.new("NumberValue")
clock.Value = 14.5
clock.Changed:Connect(function(value)
	Lighting.ClockTime = value % 24
end)

local function apply(isNight, instant)
	local look = isNight and LOOKS.Night or LOOKS.Day
	local info = TweenInfo.new(instant and 0 or Config.Night.FadeTime, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)

	local function tween(object, goal)
		if instant then
			for key, value in goal do
				object[key] = value
			end
		else
			TweenService:Create(object, info, goal):Play()
		end
	end

	tween(Lighting, look.Lighting)
	for _, className in { "Atmosphere", "ColorCorrectionEffect", "BloomEffect", "SunRaysEffect" } do
		local effect = Lighting:FindFirstChildOfClass(className)
		if effect then
			tween(effect, look[className])
		end
	end

	-- the sun sets going into night (afternoon -> midnight), and rises in the morning (midnight -> afternoon)
	if instant then
		clock.Value = isNight and 0 or 14.5
	elseif isNight then
		clock.Value = clock.Value % 24
		tween(clock, { Value = 24 })
	else
		clock.Value = 0
		tween(clock, { Value = 14.5 })
	end

	local scenery = workspace:FindFirstChild("Scenery")
	if scenery then
		for _, part in scenery:GetChildren() do
			if part.Name == "Cloud" then
				tween(part, look.Cloud)
			end
		end
	end
	for _, lamp in CollectionService:GetTagged("Lantern") do
		lamp.Material = isNight and Enum.Material.Neon or Enum.Material.SmoothPlastic
		tween(lamp, look.Lantern)
		local light = lamp:FindFirstChildOfClass("PointLight")
		if light then
			light.Enabled = isNight
		end
	end
end

function DayNight.Start()
	workspace:GetAttributeChangedSignal("Night"):Connect(function()
		apply(workspace:GetAttribute("Night") == true, false)
	end)
	-- if you join in the middle of a night, start dark straight away
	task.spawn(function()
		task.wait(2) -- give the map a moment to load
		apply(workspace:GetAttribute("Night") == true, true)
	end)
	-- lanterns that load in later (far away parts of the map) match the current time of day
	CollectionService:GetInstanceAddedSignal("Lantern"):Connect(function(lamp)
		local isNight = workspace:GetAttribute("Night") == true
		lamp.Material = isNight and Enum.Material.Neon or Enum.Material.SmoothPlastic
		lamp.Color = (isNight and LOOKS.Night or LOOKS.Day).Lantern.Color
		local light = lamp:FindFirstChildOfClass("PointLight") or lamp:WaitForChild("PointLight", 5)
		if light then
			light.Enabled = isNight
		end
	end)
end

return DayNight
