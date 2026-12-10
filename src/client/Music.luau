-- Calm background music. The track list is Config.MusicIds.
-- A small button on the left, under My Rocks and Index, turns it on and off.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local Music = {}

function Music.Start()
	local ids = Config.MusicIds
	if #ids == 0 then
		print("[Roll a Rock] No music yet: add audio IDs to MusicIds in src/shared/Config.luau")
		return
	end

	local sound = Instance.new("Sound")
	sound.Name = "BackgroundMusic"
	sound.Volume = Config.MusicVolume
	sound.Parent = SoundService

	local enabled = true
	local index = 0

	local function playNext()
		if not enabled then
			return
		end
		index = index % #ids + 1
		sound.SoundId = "rbxassetid://" .. tostring(ids[index])
		sound:Play()
	end
	sound.Ended:Connect(playNext)

	-- On/off button
	local gui = Instance.new("ScreenGui")
	gui.Name = "MusicButton"
	gui.ResetOnSpawn = false
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local button = Instance.new("TextButton")
	button.AnchorPoint = Vector2.new(0, 0.5)
	button.Position = UDim2.new(0, 12, 0.42, 176)
	button.Size = UDim2.fromOffset(130, 40)
	button.BackgroundColor3 = Color3.fromRGB(120, 110, 200)
	button.Font = Enum.Font.FredokaOne
	button.TextColor3 = Color3.new(1, 1, 1)
	button.TextScaled = true
	Instance.new("UICorner", button).CornerRadius = UDim.new(0, 12)
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Color = Color3.fromRGB(30, 30, 45)
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = button
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 8)
	padding.PaddingBottom = UDim.new(0, 8)
	padding.Parent = button
	button.Parent = gui

	local function refresh()
		button.Text = enabled and "Music: On" or "Music: Off"
	end
	button.Activated:Connect(function()
		enabled = not enabled
		if enabled then
			if sound.TimePosition > 0 then
				sound:Resume()
			else
				playNext()
			end
		else
			sound:Pause()
		end
		refresh()
	end)

	refresh()
	playNext()
end

return Music
