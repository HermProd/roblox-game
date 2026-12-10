-- Starts everything on the player's side.
local Client = script.Parent

require(Client.Effects).Start()
require(Client.DayNight).Start()
require(Client.Weather).Start()
require(Client.PetAnimator).Start()
require(Client.Toast).Start()
require(Client.Hud).Start()
require(Client.Sidebar).Start()
require(Client.RaceClient).Start()
require(Client.PlotClient).Start()
require(Client.SellClient).Start()
require(Client.PetsUI).Start()
require(Client.DailyClient).Start()
require(Client.CustomizeUI).Start()
require(Client.VisitUI).Start()
require(Client.Music).Start()
require(Client.Tutorial).Start()
require(Client.AdminUI).Start()

-- The game's UI style on every screen, and thick outlined text on the signs in the world
local UIKit = require(Client.UIKit)
local playerGui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
local function isOurs(screen)
	return screen:IsA("ScreenGui") and screen.Name ~= "TouchGui" and screen.Name ~= "Freecam" -- leave Roblox's own controls alone
end
for _, screen in playerGui:GetChildren() do
	if isOurs(screen) then
		UIKit.autoPolish(screen)
	end
end
playerGui.ChildAdded:Connect(function(screen)
	if isOurs(screen) then
		UIKit.autoPolish(screen)
	end
end)
UIKit.polishWorld()

print("Roll a Rock: client started")
