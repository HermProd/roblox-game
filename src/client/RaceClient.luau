-- During a race: the camera follows your rock. Steer with A/D, the arrow keys,
-- a controller's left stick or D-pad, or the on-screen arrows on phones.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local RaceClient = {}

local STEER_STRENGTH = 45 -- how hard you can push your rock sideways

local player = Players.LocalPlayer

-- Left stick (with a small dead zone so it doesn't drift) and D-pad
local function gamepadDirection()
	if not UserInputService.GamepadEnabled then
		return 0
	end
	local direction = 0
	for _, input in UserInputService:GetGamepadState(Enum.UserInputType.Gamepad1) do
		if input.KeyCode == Enum.KeyCode.Thumbstick1 and math.abs(input.Position.X) > 0.2 then
			direction += input.Position.X
		end
	end
	if UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, Enum.KeyCode.DPadRight) then
		direction += 1
	end
	if UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, Enum.KeyCode.DPadLeft) then
		direction -= 1
	end
	return direction
end

function RaceClient.Start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local ball = nil
	local touchDirection = 0

	-- On-screen arrow buttons for phones and tablets
	local controls = Instance.new("ScreenGui")
	controls.Name = "RaceControls"
	controls.ResetOnSpawn = false
	controls.Enabled = false
	controls.Parent = player:WaitForChild("PlayerGui")

	for _, info in { { "<", -1, 0 }, { ">", 1, 1 } } do
		local label, direction, side = info[1], info[2], info[3]
		local button = Instance.new("TextButton")
		button.AnchorPoint = Vector2.new(side, 1)
		button.Position = UDim2.new(side, side == 0 and 30 or -30, 1, -40)
		button.Size = UDim2.fromOffset(110, 110)
		button.BackgroundColor3 = Color3.fromRGB(60, 55, 90)
		button.BackgroundTransparency = 0.2
		button.Font = Enum.Font.FredokaOne
		button.Text = label
		button.TextColor3 = Color3.new(1, 1, 1)
		button.TextScaled = true
		Instance.new("UICorner", button).CornerRadius = UDim.new(0.5, 0)
		button.Parent = controls

		button.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
				touchDirection = direction
			end
		end)
		button.InputEnded:Connect(function(input)
			if (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1) and touchDirection == direction then
				touchDirection = 0
			end
		end)
	end

	remotes:WaitForChild("RaceBall").OnClientEvent:Connect(function(isRacing)
		local camera = workspace.CurrentCamera
		if isRacing then
			local folder = workspace:WaitForChild("RaceRocks", 10)
			local found = folder and folder:WaitForChild("RaceRock_" .. player.UserId, 10)
			if not found then
				return
			end
			ball = found
			camera.CameraSubject = ball
			controls.Enabled = UserInputService.TouchEnabled
		else
			ball = nil
			touchDirection = 0
			controls.Enabled = false
			local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if humanoid then
				camera.CameraSubject = humanoid
			end
		end
	end)

	RunService.Heartbeat:Connect(function(dt)
		if not ball or not ball.Parent or ball.Anchored then
			return
		end
		if UserInputService:GetFocusedTextBox() then
			return -- typing in chat
		end

		local direction = touchDirection
		if UserInputService:IsKeyDown(Enum.KeyCode.D) or UserInputService:IsKeyDown(Enum.KeyCode.Right) then
			direction += 1
		end
		if UserInputService:IsKeyDown(Enum.KeyCode.A) or UserInputService:IsKeyDown(Enum.KeyCode.Left) then
			direction -= 1
		end
		direction += gamepadDirection()
		direction = math.clamp(direction, -1, 1)
		if direction == 0 then
			return
		end

		-- "Right" from where the camera is looking, kept flat
		local right = workspace.CurrentCamera.CFrame.RightVector
		right = Vector3.new(right.X, 0, right.Z)
		if right.Magnitude < 0.01 then
			return
		end
		ball:ApplyImpulse(right.Unit * direction * ball.AssemblyMass * STEER_STRENGTH * dt)
	end)
end

return RaceClient
