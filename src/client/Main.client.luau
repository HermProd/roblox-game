-- Starts everything on the player's side.
local Client = script.Parent

require(Client.Hud).Start()
require(Client.RaceClient).Start()

print("Roll a Rock: client started")
