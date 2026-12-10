-- Creates the RemoteEvents the server and clients use to talk to each other.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local folder = Instance.new("Folder")
folder.Name = "Remotes"

local function make(className, name)
	local remote = Instance.new(className)
	remote.Name = name
	remote.Parent = folder
	return remote
end

local Remotes = {
	RollResult = make("RemoteEvent", "RollResult"), -- server -> player: you rolled this rock
	Announce = make("RemoteEvent", "Announce"), -- server -> players: big message on screen
	InventoryUpdate = make("RemoteEvent", "InventoryUpdate"), -- server -> player: your rocks changed
	RaceBall = make("RemoteEvent", "RaceBall"), -- server -> player: your race rock is ready / race is over
	GetInventory = make("RemoteFunction", "GetInventory"), -- player -> server: what rocks do I have?
	OpenMutation = make("RemoteEvent", "OpenMutation"), -- server -> player: open the Mutation Station screen
	Mutate = make("RemoteFunction", "Mutate"), -- player -> server: mutate 5 of this rock
}

folder.Parent = ReplicatedStorage

return Remotes
