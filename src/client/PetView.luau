-- A little 3D picture of a pet for menus (a ViewportFrame with the pet's model in it).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local PetModels = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PetModels"))

local PetView = {}

local spinning = setmetatable({}, { __mode = "k" }) -- [model] = true

-- props: Size, Position, AnchorPoint, Parent... spin = slowly turn around
function PetView.Make(id, props, spin)
	local view = Instance.new("ViewportFrame")
	view.BackgroundTransparency = 1
	view.Ambient = Color3.fromRGB(200, 200, 210)
	view.LightColor = Color3.fromRGB(255, 255, 255)
	view.LightDirection = Vector3.new(-1, -2, -1.5)
	for key, value in props do
		if key ~= "Parent" then
			view[key] = value
		end
	end
	local model = PetModels.Build(id)
	if model then
		local camera = Instance.new("Camera")
		camera.FieldOfView = 30
		camera.Parent = view
		view.CurrentCamera = camera
		local cf, size = model:GetBoundingBox()
		local distance = math.max(size.X, size.Y, size.Z) * 2.6
		-- looking at its face (the front is -Z), a little from above and to the side
		local from = cf.Position + Vector3.new(distance * 0.35, distance * 0.3, -distance)
		camera.CFrame = CFrame.lookAt(from, cf.Position)
		model.Parent = view
		if spin then
			spinning[model] = { pivot = model:GetPivot(), start = os.clock() }
		end
	end
	view.Parent = props.Parent
	return view
end

RunService.RenderStepped:Connect(function()
	for model, info in spinning do
		if model.Parent then
			local angle = (os.clock() - info.start) * 1.2
			model:PivotTo(info.pivot * CFrame.Angles(0, math.sin(angle) * 0.8, 0)) -- sways side to side
		end
	end
end)

return PetView
