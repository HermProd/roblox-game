-- The Great Rock Roll: everyone's best rock races down a big hill.
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local formatNumber = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Format")).Number

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(script.Parent.Remotes)
local PlayerData = require(script.Parent.PlayerData)
local RockModel = require(script.Parent.RockModel)
local Quests = require(script.Parent.Quests)

local Race = {}

-- Hill shape: top and bottom of the ramp (the middle of its surface).
-- The hill is far away from the main map, so nobody sees it until a race starts:
-- then racers are teleported to a deck at the top, and back where they were afterwards.
local TOP = Vector3.new(2400, 200, -420)
local BOTTOM = Vector3.new(2400, 2, 420)
local WIDTH = 50
local BALL_SIZE = 4

local LENGTH = (BOTTOM - TOP).Magnitude
-- Ramp's CFrame: its front (-Z) points downhill, +Z is the top end
local TRACK = CFrame.lookAt((TOP + BOTTOM) / 2, BOTTOM)

-- Invisible barriers only block race rocks, so players can still walk around freely
PhysicsService:RegisterCollisionGroup("RaceRocks")
PhysicsService:RegisterCollisionGroup("RaceBarrier")
PhysicsService:CollisionGroupSetCollidable("RaceBarrier", "Default", false)
PhysicsService:CollisionGroupSetCollidable("RaceBarrier", "RaceRocks", true)

-- So the map can build a mountain under the hill
Race.Track = { Top = TOP, Bottom = BOTTOM, Width = WIDTH }

local finishLine = nil
local rocksModel = nil
local active = false
local currentBalls = {} -- [player] = ball
local savedSpots = {} -- [player] = where they were standing before the race
local deck = nil -- where racers stand and watch during the race

local function part(parent, props)
	local p = Instance.new("Part")
	p.Anchored = true
	for key, value in props do
		p[key] = value
	end
	p.Parent = parent
	return p
end

local function ordinal(n)
	local endings = { "st", "nd", "rd" }
	local lastTwo = n % 100
	if lastTwo >= 11 and lastTwo <= 13 then
		return n .. "th"
	end
	return n .. (endings[n % 10] or "th")
end

-- A flat deck behind the starting line where racers stand during the race
local function buildDeck()
	local spot = (TRACK * CFrame.new(0, 0, LENGTH / 2 + 16)).Position
	deck = part(workspace, {
		Name = "RaceDeck",
		Size = Vector3.new(WIDTH + 10, 2, 22),
		CFrame = CFrame.new(spot.X, TOP.Y + 2, spot.Z),
		Color = Color3.fromRGB(190, 135, 85),
		Material = Enum.Material.WoodPlanks,
	})
	deck.Parent = workspace:FindFirstChild("RaceHill") or workspace
end

function Race.BuildTrack()
	local hill = Instance.new("Model")
	hill.Name = "RaceHill"
	hill.ModelStreamingMode = Enum.ModelStreamingMode.Persistent

	local wood = Color3.fromRGB(215, 150, 95)
	local stone = Color3.fromRGB(175, 165, 190)

	part(hill, {
		Name = "Ramp",
		Size = Vector3.new(WIDTH, 2, LENGTH),
		CFrame = TRACK,
		Color = Color3.fromRGB(110, 210, 85),
		Material = Enum.Material.Grass,
	})
	for _, side in { -1, 1 } do
		part(hill, {
			Name = "SideWall",
			Size = Vector3.new(2, 12, LENGTH),
			CFrame = TRACK * CFrame.new(side * (WIDTH / 2 + 1), 5, 0),
			Color = wood,
			Material = Enum.Material.WoodPlanks,
		})
	end
	part(hill, {
		Name = "BackWall",
		Size = Vector3.new(WIDTH + 4, 12, 2),
		CFrame = TRACK * CFrame.new(0, 5, LENGTH / 2 + 1),
		Color = wood,
		Material = Enum.Material.WoodPlanks,
	})

	-- Boulders scattered down the hill (same layout every time)
	local rng = Random.new(42)
	for _ = 1, 25 do
		local z = LENGTH / 2 - 80 - rng:NextNumber() * (LENGTH - 140)
		local x = rng:NextNumber(-WIDTH / 2 + 4, WIDTH / 2 - 4)
		part(hill, {
			Name = "Boulder",
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * rng:NextNumber(4, 7),
			CFrame = TRACK * CFrame.new(x, 1, z),
			Color = stone,
			Material = Enum.Material.SmoothPlastic,
		})
	end

	-- Logs blocking half the track, alternating sides, so you have to steer
	local logCount = 6
	for i = 1, logCount do
		local z = LENGTH / 2 - 60 - (LENGTH - 140) * (i / (logCount + 1))
		local side = (i % 2 == 0) and 1 or -1
		part(hill, {
			Name = "Log",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(WIDTH / 2, 3, 3),
			CFrame = TRACK * CFrame.new(side * WIDTH / 4, 2, z),
			Color = wood,
			Material = Enum.Material.Wood,
		})
	end

	-- Flat finish area at the bottom
	local floorTop = BOTTOM.Y + TRACK.UpVector.Y
	local floorLength = 120
	part(hill, {
		Name = "FinishFloor",
		Size = Vector3.new(WIDTH + 20, 2, floorLength),
		CFrame = CFrame.new(BOTTOM.X, floorTop - 1, BOTTOM.Z + floorLength / 2),
		Color = Color3.fromRGB(120, 200, 95),
		Material = Enum.Material.Grass,
	})
	for _, side in { -1, 1 } do
		part(hill, {
			Name = "FinishWall",
			Size = Vector3.new(2, 8, floorLength),
			CFrame = CFrame.new(BOTTOM.X + side * (WIDTH / 2 + 11), floorTop + 4, BOTTOM.Z + floorLength / 2),
			Color = wood,
			Material = Enum.Material.WoodPlanks,
		})
	end
	part(hill, {
		Name = "EndWall",
		Size = Vector3.new(WIDTH + 24, 8, 2),
		CFrame = CFrame.new(BOTTOM.X, floorTop + 4, BOTTOM.Z + floorLength + 1),
		Color = wood,
		Material = Enum.Material.WoodPlanks,
	})

	-- Tall invisible walls so rocks can't bounce or fly out of the track
	local function barrier(cframe, size)
		part(hill, {
			Name = "InvisibleBarrier",
			Size = size,
			CFrame = cframe,
			Transparency = 1,
			CanQuery = false,
			CanTouch = false,
			CollisionGroup = "RaceBarrier",
		})
	end
	local BARRIER_HEIGHT = 80
	for _, side in { -1, 1 } do
		-- along the hill (same spot as the wooden walls, but much taller)
		barrier(TRACK * CFrame.new(side * (WIDTH / 2 + 1), BARRIER_HEIGHT / 2 - 1, 0), Vector3.new(2, BARRIER_HEIGHT, LENGTH + 4))
		-- along the finish area
		barrier(
			CFrame.new(BOTTOM.X + side * (WIDTH / 2 + 11), floorTop + BARRIER_HEIGHT / 2, BOTTOM.Z + floorLength / 2),
			Vector3.new(2, BARRIER_HEIGHT, floorLength)
		)
	end
	barrier(TRACK * CFrame.new(0, BARRIER_HEIGHT / 2 - 1, LENGTH / 2 + 1), Vector3.new(WIDTH + 4, BARRIER_HEIGHT, 2)) -- behind the start
	barrier(CFrame.new(BOTTOM.X, floorTop + BARRIER_HEIGHT / 2, BOTTOM.Z + floorLength + 1), Vector3.new(WIDTH + 24, BARRIER_HEIGHT, 2)) -- end of the finish area
	-- where the hill meets the wider finish area, close the gaps at the sides
	for _, side in { -1, 1 } do
		barrier(CFrame.new(BOTTOM.X + side * (WIDTH / 2 + 6), floorTop + BARRIER_HEIGHT / 2, BOTTOM.Z), Vector3.new(10, BARRIER_HEIGHT, 2))
	end

	finishLine = part(hill, {
		Name = "FinishLine",
		Size = Vector3.new(WIDTH + 20, 16, 4),
		CFrame = CFrame.new(BOTTOM.X, floorTop + 8, BOTTOM.Z + 20),
		Color = Color3.new(1, 1, 1),
		Material = Enum.Material.Neon,
		Transparency = 0.7,
		CanCollide = false,
	})
	RockModel.AddLabel(finishLine, "FINISH", Color3.fromRGB(255, 220, 90), 11).MaxDistance = 400

	local startMarker = part(hill, {
		Name = "StartMarker",
		Size = Vector3.new(1, 1, 1),
		CFrame = TRACK * CFrame.new(0, 10, LENGTH / 2 - 5),
		Transparency = 1,
		CanCollide = false,
	})
	RockModel.AddLabel(startMarker, "THE GREAT ROCK ROLL", Color3.fromRGB(255, 220, 90), 6).MaxDistance = 600

	hill.Parent = workspace

	rocksModel = Instance.new("Model")
	rocksModel.Name = "RaceRocks"
	rocksModel.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	rocksModel.Parent = workspace
	buildDeck()
end

function Race.IsActive()
	return active
end

-- Stop the player's character from walking around while they steer their rock.
local function setFrozen(player, frozen)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	if frozen then
		humanoid:SetAttribute("SavedWalkSpeed", humanoid.WalkSpeed)
		humanoid:SetAttribute("SavedJumpPower", humanoid.JumpPower)
		humanoid:SetAttribute("SavedJumpHeight", humanoid.JumpHeight)
		humanoid.WalkSpeed = 0
		humanoid.JumpPower = 0
		humanoid.JumpHeight = 0
	elseif humanoid:GetAttribute("SavedWalkSpeed") then
		humanoid.WalkSpeed = humanoid:GetAttribute("SavedWalkSpeed")
		humanoid.JumpPower = humanoid:GetAttribute("SavedJumpPower")
		humanoid.JumpHeight = humanoid:GetAttribute("SavedJumpHeight")
	end
end

local function runRace()
	local racers = {}
	for _, player in Players:GetPlayers() do
		if PlayerData.Get(player) then
			table.insert(racers, player)
		end
	end
	if #racers == 0 then
		return
	end

	Remotes.Announce:FireAllClients("THE GREAT ROCK ROLL IS STARTING!", 3)

	-- Line everyone's best rock up at the top
	local perRow = 8
	local spacing = (WIDTH - 10) / (perRow - 1)
	for i, player in racers do
		local column = (i - 1) % perRow
		local row = math.floor((i - 1) / perRow)
		local x = -WIDTH / 2 + 5 + column * spacing
		local z = LENGTH / 2 - 6 - row * 7

		local ball = RockModel.Create(player:GetAttribute("BestRock") or "PebblePete", BALL_SIZE)
		ball.Name = "RaceRock_" .. player.UserId
		ball:SetAttribute("OwnerUserId", player.UserId)
		ball.Anchored = true
		ball.CollisionGroup = "RaceRocks"
		ball.CustomPhysicalProperties = PhysicalProperties.new(1.5, 0.4, 0.3) -- density, friction, bounciness
		ball.CFrame = TRACK * CFrame.new(x, 1 + BALL_SIZE / 2 + 0.2, z)
		ball.Parent = rocksModel

		currentBalls[player] = ball

		-- Teleport to the deck at the top of the hill
		local character = player.Character
		if character and character:FindFirstChild("HumanoidRootPart") then
			savedSpots[player] = character:GetPivot()
			local offset = Vector3.new(-WIDTH / 2 + 5 + column * spacing, 0, row * 3 - 4)
			character:PivotTo(CFrame.lookAt(deck.Position + offset + Vector3.new(0, 4, 0), deck.Position + offset + Vector3.new(0, 4, -10)))
		end
		player.ReplicationFocus = ball -- keep the world loaded around their rock as it rolls
		setFrozen(player, true)
		Remotes.RaceBall:FireClient(player, true)
	end

	task.wait(3)
	for n = Config.RaceCountdown, 1, -1 do
		Remotes.Announce:FireAllClients(tostring(n), 1)
		task.wait(1)
	end
	Remotes.Announce:FireAllClients("GO! Steer left and right!", 2)

	for player, ball in currentBalls do
		ball.Anchored = false
		if player.Parent then
			pcall(function()
				ball:SetNetworkOwner(player) -- lets the player steer smoothly
			end)
		end
	end

	-- Watch the finish line
	local finishOrder = {}
	local finished = {}
	local connection = finishLine.Touched:Connect(function(hit)
		local userId = hit:GetAttribute("OwnerUserId")
		local player = userId and Players:GetPlayerByUserId(userId)
		if not player or finished[player] or currentBalls[player] ~= hit then
			return
		end
		finished[player] = true
		table.insert(finishOrder, player)
		Remotes.Announce:FireAllClients(player.DisplayName .. " finished " .. ordinal(#finishOrder) .. "!", 2)
	end)

	-- The clock: anyone who hasn't finished when it runs out gets nothing
	local deadline = os.clock() + Config.RaceTimeLimit
	workspace:SetAttribute("RaceEndTime", workspace:GetServerTimeNow() + Config.RaceTimeLimit) -- shown on screens (client/Hud.luau)
	local warned = false
	while os.clock() < deadline do
		if not warned and deadline - os.clock() <= 10 then
			warned = true
			Remotes.Announce:FireAllClients("10 seconds left!", 1.5)
		end
		local stillRacing = 0
		for player in currentBalls do
			if player.Parent and not finished[player] then
				stillRacing += 1
			end
		end
		if stillRacing == 0 then
			break
		end
		task.wait(0.25)
	end
	connection:Disconnect()
	workspace:SetAttribute("RaceEndTime", nil)

	-- Who ran out of time
	local didNotFinish = 0
	for player in currentBalls do
		if player.Parent and not finished[player] then
			didNotFinish += 1
			Remotes.Toast:FireClient(player, "Time's up! You didn't finish, so no coins this time.", Color3.fromRGB(255, 140, 120))
		end
	end

	-- Prizes
	local medals = { "1st", "2nd", "3rd" }
	local lines = {}
	for place, player in finishOrder do
		local reward = Config.RaceRewards[place] or Config.FinishReward
		if player.Parent then
			PlayerData.AddCoins(player, reward)
			if place == 1 then
				PlayerData.AddWin(player)
			end
			Quests.Increment(player, "RaceFinish", 1)
			if place <= 3 then
				Quests.Increment(player, "RaceTop3", 1)
			end
		end
		if medals[place] then
			table.insert(lines, medals[place] .. ": " .. player.DisplayName .. " (+" .. formatNumber(reward) .. " coins)")
		end
	end

	if didNotFinish > 0 then
		table.insert(lines, didNotFinish .. " didn't finish in time (no coins)")
	end
	if #finishOrder == 0 then
		Remotes.Announce:FireAllClients("Time's up! Nobody made it to the bottom!", 4)
	else
		Remotes.Announce:FireAllClients("RACE RESULTS\n" .. table.concat(lines, "\n"), 6)
	end
	task.wait(4)
end

-- Runs one whole race. Always cleans up, even if something goes wrong.
function Race.Run()
	if active then
		return
	end
	active = true
	workspace:SetAttribute("RaceActive", true)

	local ok, err = pcall(runRace)
	if not ok then
		warn("[Roll a Rock] Race error: " .. tostring(err))
	end

	for player, ball in currentBalls do
		ball:Destroy()
		if player.Parent then
			setFrozen(player, false)
			Remotes.RaceBall:FireClient(player, false)
			player.ReplicationFocus = nil
			-- back to where they were before the race
			local character = player.Character
			local spot = savedSpots[player]
			if character and spot then
				character:PivotTo(spot)
			end
		end
	end
	table.clear(currentBalls)
	table.clear(savedSpots)

	active = false
	workspace:SetAttribute("RaceEndTime", nil)
	workspace:SetAttribute("RaceActive", false)
end

return Race
