-- A short tutorial for brand-new players: a banner at the top of the screen says what to do,
-- and a glowing trail and bouncing marker point the way.
--   1. Roll a rock at the Rock Roller
--   2. Put it in a mine slot on your plot
--   3. Walk into the minecart to collect the coins it mined
--   4. "You're all set!"
-- It shows once (the server remembers it's done, see PlayerData). Skip ends it right away.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local UIKit = require(script.Parent.UIKit)
local new, rounded, outline, text = UIKit.new, UIKit.rounded, UIKit.outline, UIKit.text

local Tutorial = {}

local player = Players.LocalPlayer
local GOLD = Color3.fromRGB(255, 210, 60)

-- "press E" / "press X" / "tap Roll", depending on what they play with
local function pressText(action)
	if UserInputService.GamepadEnabled and not UserInputService.KeyboardEnabled then
		return "press X to " .. action
	elseif UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
		return "tap the button to " .. action
	end
	return "press E to " .. action
end

local function myPlot()
	local folder = workspace:FindFirstChild("Plots")
	if not folder then
		return nil
	end
	for _, plot in folder:GetChildren() do
		if plot:GetAttribute("OwnerUserId") == player.UserId then
			return plot
		end
	end
	return nil
end

local function rootPart()
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart")
end

function Tutorial.Start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local tutorialRemote = remotes:WaitForChild("Tutorial")
	task.spawn(function()
		local ok, show = pcall(function()
			return tutorialRemote:InvokeServer("Get")
		end)
		if not ok or not show then
			return
		end

		local rolled = false
		local rollConnection = remotes:WaitForChild("RollResult").OnClientEvent:Connect(function()
			rolled = true
		end)

		---------------------------------------------------------------- Banner
		local gui = new("ScreenGui", { Name = "Tutorial", ResetOnSpawn = false, DisplayOrder = 4, Parent = player:WaitForChild("PlayerGui") })
		local banner = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 132), -- under the timer pills at the top
			Size = UDim2.fromOffset(560, 86),
			BackgroundColor3 = Color3.fromRGB(60, 45, 95),
			Parent = gui,
		}, { rounded(UDim.new(0, 16)), outline(3), new("UISizeConstraint", { MaxSize = Vector2.new(560, 86) }) })
		banner.Size = UDim2.new(0.9, 0, 0, 86)
		local stepLabel = text({
			Position = UDim2.fromOffset(16, 8),
			Size = UDim2.new(1, -130, 0, 22),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = GOLD,
			Text = "",
			Parent = banner,
		})
		local message = text({
			Position = UDim2.fromOffset(16, 32),
			Size = UDim2.new(1, -130, 0, 46),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextWrapped = true,
			Text = "",
			Parent = banner,
		})
		local finished = false
		local skip = new("TextButton", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -14, 0.5, 0),
			Size = UDim2.fromOffset(96, 44),
			BackgroundColor3 = Color3.fromRGB(120, 115, 135),
			Text = "Skip",
			TextColor3 = Color3.new(1, 1, 1),
			Font = UIKit.FONT,
			TextScaled = true,
			Parent = banner,
		}, { rounded(UDim.new(0, 12)), outline(2), new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }) })
		skip.Activated:Connect(function()
			finished = true
		end)
		local scale = new("UIScale", { Scale = 1, Parent = banner })
		local function pop()
			scale.Scale = 0.8
			TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		end

		---------------------------------------------------------------- Pointer (trail + bouncing marker)
		local marker = new("Part", {
			Name = "TutorialMarker",
			Anchored = true,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			Transparency = 1,
			Size = Vector3.new(1, 1, 1),
			Parent = workspace,
		})
		local markerAttachment = new("Attachment", { Parent = marker })
		local playerAttachment = new("Attachment", { Name = "TutorialAttachment" })
		local beam = new("Beam", {
			Attachment0 = playerAttachment,
			Attachment1 = markerAttachment,
			Color = ColorSequence.new(GOLD),
			LightEmission = 1,
			FaceCamera = true,
			Width0 = 0.6,
			Width1 = 0.6,
			Segments = 20,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.9),
				NumberSequenceKeypoint.new(0.15, 0.35),
				NumberSequenceKeypoint.new(1, 0.2),
			}),
			Parent = marker,
		})
		local sign = new("BillboardGui", {
			Size = UDim2.fromOffset(90, 110),
			StudsOffset = Vector3.new(0, 4, 0),
			AlwaysOnTop = true,
			Parent = marker,
		})
		local bob = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = sign })
		-- a down arrow: a square turned 45 degrees under a short stem
		new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 0),
			Size = UDim2.fromOffset(22, 44),
			BackgroundColor3 = GOLD,
			Parent = bob,
		}, { rounded(UDim.new(0, 6)), outline(3) })
		new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0, 52),
			Size = UDim2.fromOffset(40, 40),
			Rotation = 45,
			BackgroundColor3 = GOLD,
			Parent = bob,
		}, { rounded(UDim.new(0, 6)), outline(3) })
		local distanceLabel = text({
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, 0),
			Size = UDim2.new(1, 0, 0, 24),
			Text = "",
			Parent = bob,
		})

		local target = nil -- Vector3 to point at, or nil to hide the pointer
		local heartbeat = RunService.Heartbeat:Connect(function()
			local root = rootPart()
			if root and playerAttachment.Parent ~= root then
				playerAttachment.Parent = root
			end
			local show = target ~= nil and root ~= nil
			beam.Enabled = show
			sign.Enabled = show
			if show then
				marker.Position = target
				bob.Position = UDim2.fromOffset(0, -math.abs(math.sin(os.clock() * 3)) * 14)
				local distance = (root.Position - target).Magnitude
				distanceLabel.Text = distance > 15 and (math.floor(distance) .. "m") or ""
				beam.Enabled = distance > 8
			end
		end)

		---------------------------------------------------------------- Steps
		local function slotPosition(plot)
			local cf = plot:GetAttribute("PlotCFrame")
			return cf and (cf * CFrame.new(0, 3, 6)).Position -- mine slot 1, middle of the front row
		end
		local function hasMiningRock(plot)
			for _, rock in CollectionService:GetTagged("MinerRock") do
				if rock:IsDescendantOf(plot) then
					return true
				end
			end
			return false
		end

		local steps = {
			{
				text = function()
					return "Walk to the " .. Config.Rollers[1].Name .. " and " .. pressText("roll your first rock!")
				end,
				target = function()
					local roller = workspace:FindFirstChild(Config.Rollers[1].Name)
					local base = roller and roller:FindFirstChild("Base")
					return base and base.Position + Vector3.new(0, 6, 0)
				end,
				done = function()
					return rolled
				end,
			},
			{
				text = function()
					return "Nice rock! Now go to your plot and " .. pressText("put it in a mine slot.")
				end,
				target = function()
					local plot = myPlot()
					return plot and slotPosition(plot)
				end,
				done = function()
					local plot = myPlot()
					return plot ~= nil and hasMiningRock(plot)
				end,
			},
			{
				text = function()
					return "Your rock is mining coins! Walk into the minecart to collect them."
				end,
				target = function()
					local plot = myPlot()
					return plot and plot:GetAttribute("CartPosition")
				end,
				done = function()
					local plot = myPlot()
					local cart = plot and plot:GetAttribute("CartPosition")
					local root = rootPart()
					return cart ~= nil and root ~= nil and (root.Position - cart).Magnitude < 7
				end,
			},
			{
				text = function()
					return "You're all set! Roll better rocks, unlock more slots and sell extras at the Sell Station."
				end,
				target = function()
					return nil
				end,
				wait = 7,
			},
		}

		local index = 1
		local stepStarted = os.clock()
		local function showStep()
			local step = steps[index]
			stepLabel.Text = index < #steps and ("TUTORIAL  " .. index .. "/" .. (#steps - 1)) or "TUTORIAL DONE"
			message.Text = step.text()
			skip.Text = index < #steps and "Skip" or "OK"
			stepStarted = os.clock()
			pop()
		end
		showStep()
		while not finished and gui.Parent do
			local step = steps[index]
			target = step.target()
			message.Text = step.text() -- in case they switch to a controller
			local stepDone = if step.wait then os.clock() - stepStarted >= step.wait else step.done()
			if stepDone then
				if index >= #steps then
					break
				end
				index += 1
				-- skip ahead past anything they've already done (e.g. rolled before the banner showed)
				while index < #steps and steps[index].done() do
					index += 1
				end
				showStep()
			end
			task.wait(0.25)
		end

		pcall(function()
			tutorialRemote:InvokeServer("Done")
		end)
		rollConnection:Disconnect()
		heartbeat:Disconnect()
		marker:Destroy()
		playerAttachment:Destroy()
		local fade = TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Scale = 0 })
		fade:Play()
		fade.Completed:Wait()
		gui:Destroy()
	end)
end

return Tutorial
