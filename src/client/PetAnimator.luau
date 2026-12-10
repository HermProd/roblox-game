-- Makes rocks feel alive:
--  * Your pet bobs gently when you stand still, does a happy spin every few seconds,
--    and hops along behind you when you walk.
--  * The rocks inside each Rock Roller's dome circle around and bounce.
--  * Shiny pebbles bob up and down and spin.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local PetAnimator = {}

local player = Players.LocalPlayer
local PET_OFFSET = Vector3.new(2.5, 0.5, 2.5) -- must match server/Pets.luau

local function easeInOut(x)
	return x < 0.5 and 2 * x * x or 1 - (-2 * x + 2) ^ 2 / 2
end

function PetAnimator.Start()
	local clock = 0
	local idleTime = 0
	local hopPhase = 0

	-- Your own pet. The pet is simulated on your computer, so moving its target here
	-- makes it move for everyone.
	RunService.Heartbeat:Connect(function(dt)
		clock += dt
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local target = root and root:FindFirstChild("RockPetAttachment")
		if not (target and humanoid) then
			return
		end

		local moving = humanoid.MoveDirection.Magnitude > 0.1
		local height, lean, sway, spin = 0, 0, 0, 0

		if moving then
			idleTime = 0
			hopPhase += dt * 9
			local hop = math.abs(math.sin(hopPhase))
			height = 0.2 + hop * 1.5 -- bouncy hops
			lean = -0.3 * math.cos(hopPhase) -- tips forward and back with each hop
		else
			hopPhase = 0
			idleTime += dt
			height = 0.6 + math.sin(clock * 2.2) * 0.35 -- gentle float
			sway = math.sin(clock * 1.6) * 0.15

			-- every 4 seconds of standing still: a happy spin with a little jump
			local spinStart, spinLength = 4, 0.8
			if idleTime > spinStart then
				local progress = (idleTime - spinStart) / spinLength
				if progress >= 1 then
					idleTime = 0
				else
					spin = easeInOut(progress) * math.pi * 2
					height += math.sin(progress * math.pi) * 1.2
				end
			end
		end

		target.CFrame = CFrame.new(PET_OFFSET.X, PET_OFFSET.Y + height, PET_OFFSET.Z) * CFrame.Angles(lean, spin, sway)
	end)

	-- Rocks inside the Rock Roller domes, and shiny pebbles
	RunService.RenderStepped:Connect(function()
		local t = os.clock()
		for _, pebble in CollectionService:GetTagged("Pebble") do
			local baseY = pebble:GetAttribute("BaseY")
			if baseY then
				local position = pebble.Position
				local wobble = position.X * 0.37 -- so they don't all bob in sync
				pebble.CFrame = CFrame.new(position.X, baseY + math.sin(t * 2.5 + wobble) * 0.4, position.Z) * CFrame.Angles(0, t * 1.5 + wobble, 0.3)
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
