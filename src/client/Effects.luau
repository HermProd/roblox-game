-- Small visual effects that run on each player's screen.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local Effects = {}

function Effects.Start()
	-- Rainbow rocks slowly cycle through every color
	RunService.RenderStepped:Connect(function()
		local hue = (os.clock() * 0.25) % 1
		for _, part in CollectionService:GetTagged("RainbowRock") do
			part.Color = Color3.fromHSV(hue, 0.55, 1)
		end
	end)
end

return Effects
