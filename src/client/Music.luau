-- Calm background music. The track list is Config.MusicIds.
-- A small button on the left, under My Rocks and Index, turns it on and off.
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

	local UIKit = require(script.Parent.UIKit)
	local button = UIKit.dockButton("Music", "🎵", Color3.fromRGB(110, 200, 140), 9)

	local function refresh()
		button:SetAttribute("Label", enabled and "Music: On" or "Music: Off")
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
