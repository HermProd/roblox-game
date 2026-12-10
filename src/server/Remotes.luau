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
	SidebarUpdate = make("RemoteEvent", "SidebarUpdate"), -- server -> player: quests and gifts changed
	GetSidebar = make("RemoteFunction", "GetSidebar"), -- player -> server: what are my quests and gifts?
	Claim = make("RemoteFunction", "Claim"), -- player -> server: claim a quest / bonus / gift reward
	OpenSlotPicker = make("RemoteEvent", "OpenSlotPicker"), -- server -> player: pick a rock for this mine slot
	PlotPlace = make("RemoteFunction", "PlotPlace"), -- player -> server: put this rock in that mine slot
	OpenSell = make("RemoteEvent", "OpenSell"), -- server -> player: open the Sell Station screen
	SellRock = make("RemoteFunction", "SellRock"), -- player -> server: sell some of this rock
	SellAll = make("RemoteFunction", "SellAll"), -- player -> server: sell every rock (not the ones mining)
	GetDaily = make("RemoteFunction", "GetDaily"), -- player -> server: my daily reward streak
	ClaimDaily = make("RemoteFunction", "ClaimDaily"), -- player -> server: claim today's reward
	Customize = make("RemoteFunction", "Customize"), -- player -> server: plot customization (buy, equip, place, like...)
	PetResult = make("RemoteEvent", "PetResult"), -- server -> player: you got this pet
	Pets = make("RemoteFunction", "Pets"), -- player -> server: my pets / equip / sell
	Tutorial = make("RemoteFunction", "Tutorial"), -- player -> server: should I see the tutorial? / I finished it
	AdminCommand = make("RemoteFunction", "AdminCommand"), -- admin -> server: run this admin command (the Admin menu)
	Toast = make("RemoteEvent", "Toast"), -- server -> player: small message near the bottom (e.g. "+45 coins")
}

folder.Parent = ReplicatedStorage

return Remotes
