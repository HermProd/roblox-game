-- Makes rocks feel alive:
--  * Your 3 pets each have a personality (set on the server in Pets.luau):
--      Bouncy   - can't stop hopping, even when you stand still
--      Sleepy   - dozes off when you stop, slow to keep up, snores "Zzz"
--      Zoomy    - zips around in circles and does barrel rolls while running
--      Curious  - looks all around and wanders a little to sniff things out
--      Shy      - hides behind you when you stop and peeks out
--      Show-off - does front flips and loves to be seen
--  * They turn to look at you when you stop, jump when you jump,
--    and pop up little emote bubbles now and then.
--  * The rocks inside each Rock Roller's dome circle around and bounce.
--  * Shiny pebbles bob up and down and spin.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local PetAnimator = {}

local player = Players.LocalPlayer

-- must match Pets.Offsets in server/Pets.luau
local OFFSETS = {
	Vector3.new(2.8, 0.5, 2.5),
	Vector3.new(-2.8, 0.5, 2.5),
	Vector3.new(0, 0.5, 5),
}

local EMOTES = {
	Bouncy = { "Boing!", "Wheee!", "♪" },
	Sleepy = { "Zzz", "*yawn*", "zz..." },
	Zoomy = { "Zoom!", "Nyoom!", ">>>" },
	Curious = { "?", "Ooh!", "What's that?" },
	Shy = { "...", "hi...", "♡" },
	["Show-off"] = { "★", "Ta-da!", "Look!" },
}

local function easeInOut(x)
	return x < 0.5 and 2 * x * x or 1 - (-2 * x + 2) ^ 2 / 2
end

-- A little speech bubble that floats up above a pet and fades away
local function emote(pet, text)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(110, 34)
	gui.StudsOffset = Vector3.new(0, 3.2, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 60
	gui.Adornee = pet
	local bubble = Instance.new("TextLabel")
	bubble.AutomaticSize = Enum.AutomaticSize.X
	bubble.Size = UDim2.fromOffset(0, 30)
	bubble.AnchorPoint = Vector2.new(0.5, 0.5)
	bubble.Position = UDim2.fromScale(0.5, 0.5)
	bubble.BackgroundColor3 = Color3.new(1, 1, 1)
	bubble.TextColor3 = Color3.fromRGB(60, 60, 80)
	bubble.Font = Enum.Font.FredokaOne
	bubble.TextSize = 18
	bubble.Text = "  " .. text .. "  "
	bubble.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = bubble
	gui.Parent = pet

	local info = TweenInfo.new(2.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	TweenService:Create(gui, info, { StudsOffset = Vector3.new(0, 4.5, 0) }):Play()
	TweenService:Create(bubble, info, { BackgroundTransparency = 1, TextTransparency = 1 }):Play()
	task.delay(2.3, function()
		gui:Destroy()
	end)
end

-- Per-pet state, remembered between frames
local states = setmetatable({}, { __mode = "k" })

local function stateFor(pet)
	local state = states[pet]
	if not state then
		state = {
			hopPhase = math.random() * 3,
			trick = 0, -- time into the current trick (spin, flip...)
			trickTimer = 3 + math.random() * 3,
			emoteTimer = 4 + math.random() * 8,
			jump = 0,
			seed = math.random() * 10,
		}
		states[pet] = state
	end
	return state
end

-- Works out where one pet should be (relative to you) this frame
local function animate(pet, state, personality, offset, dt, clock, moving, idleTime)
	local t = clock + state.seed
	local position = offset
	local height, pitch, yaw, roll = 0, 0, 0, 0
	local lookAtPlayer = false

	-- tricks happen every few seconds
	state.trickTimer -= dt
	if state.trickTimer <= 0 and state.trick == 0 then
		state.trick = 0.001
	end
	local trickProgress
	if state.trick > 0 then
		state.trick += dt
		trickProgress = math.min(state.trick / 0.8, 1)
		if trickProgress >= 1 then
			state.trick = 0
			state.trickTimer = 3 + math.random() * 4
			trickProgress = nil
		end
	end

	if moving then
		local hopSpeed = personality == "Zoomy" and 13 or personality == "Sleepy" and 6 or 9
		local hopHeight = personality == "Bouncy" and 2.4 or personality == "Sleepy" and 0.6 or 1.5
		state.hopPhase += dt * hopSpeed
		height = 0.2 + math.abs(math.sin(state.hopPhase)) * hopHeight
		pitch = -0.3 * math.cos(state.hopPhase)
		if trickProgress and (personality == "Zoomy" or personality == "Show-off") then
			roll = easeInOut(trickProgress) * math.pi * 2 -- barrel roll!
		end
	else
		lookAtPlayer = true
		if personality == "Bouncy" then
			state.hopPhase += dt * 7
			height = 0.2 + math.abs(math.sin(state.hopPhase)) * 2
		elseif personality == "Sleepy" then
			local drowsy = math.min(idleTime / 2, 1) -- slowly nods off
			height = 0.6 - drowsy * 0.5 + math.sin(t * 1.2) * 0.12
			roll = drowsy * 0.45
			pitch = drowsy * 0.25
			lookAtPlayer = drowsy < 0.5
		elseif personality == "Zoomy" then
			local angle = t * 4
			position = offset + Vector3.new(math.cos(angle) * 1.6, 0, math.sin(angle) * 1.6)
			height = 0.6 + math.sin(t * 8) * 0.3
			lookAtPlayer = false
			yaw = -angle
		elseif personality == "Curious" then
			height = 0.6 + math.sin(t * 2) * 0.3
			yaw = math.sin(t * 0.9) * 1.1 -- looks left and right
			roll = math.sin(t * 0.6) * 0.2 -- head tilt
			position = offset + Vector3.new(math.sin(t * 0.5) * 1.2, 0, math.cos(t * 0.4) * 1)
		elseif personality == "Shy" then
			-- tucks in behind you, and every so often peeks out to the side
			local peek = math.max(0, math.sin(t * 0.7)) ^ 4
			position = Vector3.new(offset.X * 0.3 + peek * 1.8 * math.sign(offset.X + 0.1), offset.Y, offset.Z + 1.5)
			height = 0.3 + math.sin(t * 2.5) * 0.1
		else -- Show-off and anything else: gentle float
			height = 0.6 + math.sin(t * 2.2) * 0.35
		end

		if trickProgress then
			if personality == "Show-off" then
				pitch = -easeInOut(trickProgress) * math.pi * 2 -- front flip
				height += math.sin(trickProgress * math.pi) * 2.5
			elseif personality ~= "Sleepy" and personality ~= "Shy" then
				yaw += easeInOut(trickProgress) * math.pi * 2 -- happy spin
				height += math.sin(trickProgress * math.pi) * 1.2
			end
		end
	end

	-- jump when you jump (a little later for pets further back)
	if state.jump > 0 then
		state.jump += dt
		local p = state.jump / 0.5
		if p >= 1 then
			state.jump = 0
		elseif p > 0 then
			height += math.sin(p * math.pi) * 3
		end
	end

	-- emote bubbles
	state.emoteTimer -= dt
	if state.emoteTimer <= 0 then
		state.emoteTimer = 8 + math.random() * 10
		local list = EMOTES[personality] or EMOTES.Bouncy
		if personality ~= "Sleepy" or not moving then
			emote(pet, list[math.random(#list)])
		end
	end

	local spot = position + Vector3.new(0, height, 0)
	local facing = CFrame.new(spot)
	if lookAtPlayer then
		local toPlayer = Vector3.new(-spot.X, 0, -spot.Z)
		if toPlayer.Magnitude > 0.1 then
			facing = CFrame.lookAt(spot, spot + toPlayer)
		end
	end
	return facing * CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, roll)
end

function PetAnimator.Start()
	local clock = 0
	local idleTime = 0
	local jumped = false
	local watched = nil

	-- Your own pets. They are simulated on your computer, so moving their targets here
	-- makes them move for everyone.
	RunService.Heartbeat:Connect(function(dt)
		clock += dt
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not (root and humanoid) then
			return
		end

		local moving = humanoid.MoveDirection.Magnitude > 0.1
		idleTime = moving and 0 or idleTime + dt
		if watched ~= humanoid then
			watched = humanoid
			humanoid.StateChanged:Connect(function(_, new)
				if new == Enum.HumanoidStateType.Jumping then
					jumped = true
				end
			end)
		end
		local justJumped = jumped
		jumped = false

		for _, pet in character:GetChildren() do
			local slot = pet.Name == "RockPet" and pet:GetAttribute("Slot")
			local target = slot and root:FindFirstChild("RockPetAttachment" .. slot)
			if target then
				local state = stateFor(pet)
				if justJumped then
					state.jump = -0.12 * (slot - 1) -- wait a moment, then jump
				end
				local personality = pet:GetAttribute("Personality") or "Bouncy"
				target.CFrame = animate(pet, state, personality, OFFSETS[slot] or OFFSETS[1], dt, clock, moving, idleTime)
			end
		end
	end)

	-- Rocks inside the Rock Roller domes, and shiny pebbles
	RunService.RenderStepped:Connect(function()
		local t = os.clock()
		for _, pebble in CollectionService:GetTagged("Pebble") do
			local baseY = pebble:GetAttribute("BaseY")
			if baseY then
				local position = pebble.Position
				local wobble = position.X * 0.37 -- so they don't all bob in sync
				pebble.CFrame = CFrame.new(position.X, baseY + math.sin(t * 2.5 + wobble) * 0.4, position.Z) * CFrame.Angles(0, t * 1.5 + wobble, 0) -- no tilt, so its light beam stays straight up
			end
		end
		for _, rock in CollectionService:GetTagged("DisplayRock") do
			local center = rock:GetAttribute("OrbitCenter")
			local startAngle = rock:GetAttribute("OrbitAngle")
			if center and startAngle then
				local angle = startAngle + t * 0.7
				local outward = Vector3.new(math.cos(angle), 0, math.sin(angle))
				local bounce = math.abs(math.sin(t * 3 + startAngle * 2)) * 0.5
				local spot = center + outward * 1.6 + Vector3.new(0, bounce, 0)
				rock.CFrame = CFrame.lookAt(spot, spot + outward)
			end
		end
	end)
end

return PetAnimator
