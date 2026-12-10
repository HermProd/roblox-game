-- Small messages that float up from the bottom of the screen, like "+45 coins".
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local UIKit = require(script.Parent.UIKit)

local Toast = {}

local gui = nil

function Toast.Show(message, color)
	if not gui then
		gui = UIKit.new("ScreenGui", { Name = "Toasts", ResetOnSpawn = false, DisplayOrder = 5, Parent = Players.LocalPlayer:WaitForChild("PlayerGui") })
	end
	local label = UIKit.text({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -70),
		Size = UDim2.fromOffset(420, 34),
		Text = message,
		TextColor3 = color or UIKit.GOLD,
		Parent = gui,
	})
	local scale = UIKit.new("UIScale", { Scale = 0.6, Parent = label })
	TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	local rise = TweenService:Create(label, TweenInfo.new(1.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = UDim2.new(0.5, 0, 1, -150),
		TextTransparency = 1,
	})
	local stroke = label:FindFirstChildOfClass("UIStroke")
	TweenService:Create(stroke, TweenInfo.new(1.6), { Transparency = 1 }):Play()
	rise:Play()
	rise.Completed:Connect(function()
		label:Destroy()
	end)
end

function Toast.Start()
	ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Toast").OnClientEvent:Connect(Toast.Show)
end

return Toast
