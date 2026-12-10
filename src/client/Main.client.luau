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
require(Client.DailyClient).Start()
require(Client.CustomizeUI).Start()
require(Client.VisitUI).Start()
require(Client.Music).Start()

print("Roll a Rock: client started")
