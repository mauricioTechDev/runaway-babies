local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local MapBuilder = require(script.Parent.MapBuilder)

local BabyManager = {}

type BabyState = {
	model: Model,
	id: string,
	speed: number,
	direction: Vector3,
	nextChangeTime: number,
	collected: boolean,
	carriedBy: Player?,
}

local babies: { [string]: BabyState } = {}
local babyFolder: Folder = nil
local heartbeatConnection: RBXScriptConnection? = nil
local movementActive = false
local raycastParams: RaycastParams = nil

local BABY_HALF_WIDTH = 1
local RAY_LENGTH = 4

local function randomDirection(): Vector3
	local angle = math.random() * 2 * math.pi
	return Vector3.new(math.cos(angle), 0, math.sin(angle))
end

local function randomSpeed(): number
	return Config.BABY_SPEED_MIN + math.random() * (Config.BABY_SPEED_MAX - Config.BABY_SPEED_MIN)
end

local function randomChangeInterval(): number
	return Config.BABY_DIRECTION_CHANGE_MIN
		+ math.random() * (Config.BABY_DIRECTION_CHANGE_MAX - Config.BABY_DIRECTION_CHANGE_MIN)
end

local function castObstacleRays(position: Vector3, direction: Vector3): RaycastResult?
	local rayDirection = direction * RAY_LENGTH
	local perp = Vector3.new(-direction.Z, 0, direction.X)

	local origins = {
		position,
		position + perp * BABY_HALF_WIDTH,
		position - perp * BABY_HALF_WIDTH,
	}

	local closestResult: RaycastResult? = nil
	local closestDist = math.huge

	for _, origin in origins do
		local result = workspace:Raycast(origin, rayDirection, raycastParams)
		if result and result.Distance < closestDist then
			closestDist = result.Distance
			closestResult = result
		end
	end

	return closestResult
end

local function randomSpawnPosition(): Vector3
	local range = Config.PLAYGROUND_SIZE / 2 - 20
	local x = (math.random() * 2 - 1) * range
	local z = (math.random() * 2 - 1) * range
	return Vector3.new(x, Config.BABY_HOVER_HEIGHT, z)
end

local function createBabyModel(id: string, position: Vector3): Model
	local model = Instance.new("Model")
	model.Name = "Baby_" .. id

	-- Vehicle body (toy car)
	local body = Instance.new("Part")
	body.Name = "Body"
	body.Size = Vector3.new(2, 1.2, 4)
	body.BrickColor = BrickColor.random()
	body.Material = Enum.Material.SmoothPlastic
	body.Anchored = true
	body.CanCollide = false
	body.CFrame = CFrame.new(position)
	body.Parent = model

	-- Wheels (decorative)
	local wheelPositions = {
		Vector3.new(-1, -0.5, 1.2),
		Vector3.new(1, -0.5, 1.2),
		Vector3.new(-1, -0.5, -1.2),
		Vector3.new(1, -0.5, -1.2),
	}
	for i, offset in wheelPositions do
		local wheel = Instance.new("Part")
		wheel.Name = "Wheel" .. i
		wheel.Size = Vector3.new(0.4, 0.8, 0.8)
		wheel.Shape = Enum.PartType.Cylinder
		wheel.BrickColor = BrickColor.new("Black")
		wheel.Material = Enum.Material.SmoothPlastic
		wheel.Anchored = true
		wheel.CanCollide = false
		wheel.CFrame = body.CFrame * CFrame.new(offset)
		wheel.Parent = model

		local weld = Instance.new("WeldConstraint")
		weld.Part0 = body
		weld.Part1 = wheel
		weld.Parent = wheel
	end

	-- Baby (sits on top)
	local babyPart = Instance.new("Part")
	babyPart.Name = "BabyBody"
	babyPart.Size = Vector3.new(1.2, 1.2, 1.2)
	babyPart.Shape = Enum.PartType.Ball
	babyPart.BrickColor = BrickColor.new("Light orange")
	babyPart.Material = Enum.Material.SmoothPlastic
	babyPart.Anchored = true
	babyPart.CanCollide = false
	babyPart.CFrame = body.CFrame * CFrame.new(0, 1.2, 0)
	babyPart.Parent = model

	local babyWeld = Instance.new("WeldConstraint")
	babyWeld.Part0 = body
	babyWeld.Part1 = babyPart
	babyWeld.Parent = babyPart

	-- Baby head (smaller sphere on top)
	local head = Instance.new("Part")
	head.Name = "BabyHead"
	head.Size = Vector3.new(0.9, 0.9, 0.9)
	head.Shape = Enum.PartType.Ball
	head.BrickColor = BrickColor.new("Light orange")
	head.Material = Enum.Material.SmoothPlastic
	head.Anchored = true
	head.CanCollide = false
	head.CFrame = babyPart.CFrame * CFrame.new(0, 0.8, 0)
	head.Parent = model

	local headWeld = Instance.new("WeldConstraint")
	headWeld.Part0 = babyPart
	headWeld.Part1 = head
	headWeld.Parent = head

	-- Label
	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.new(0, 100, 0, 30)
	billboard.StudsOffset = Vector3.new(0, 2, 0)
	billboard.AlwaysOnTop = true
	billboard.Parent = head

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundTransparency = 1
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.5
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.Text = "Baby #" .. id
	label.Parent = billboard

	-- ProximityPrompt for grabbing
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "GrabPrompt"
	prompt.ActionText = "Grab Baby"
	prompt.ObjectText = "Baby #" .. id
	prompt.MaxActivationDistance = Config.GRAB_RANGE
	prompt.HoldDuration = Config.GRAB_HOLD_DURATION
	prompt.RequiresLineOfSight = false
	prompt.Parent = body

	-- ID value
	local idValue = Instance.new("StringValue")
	idValue.Name = "BabyId"
	idValue.Value = id
	idValue.Parent = model

	model.PrimaryPart = body
	return model
end

function BabyManager.init()
	babyFolder = Instance.new("Folder")
	babyFolder.Name = "Babies"
	babyFolder.Parent = workspace

	for i = 1, Config.BABY_COUNT do
		local id = tostring(i)
		local pos = randomSpawnPosition()
		local model = createBabyModel(id, pos)
		model.Parent = babyFolder

		babies[id] = {
			model = model,
			id = id,
			speed = randomSpeed(),
			direction = randomDirection(),
			nextChangeTime = os.clock() + randomChangeInterval(),
			collected = false,
			carriedBy = nil,
		}
	end
end

function BabyManager.startMovement()
	if heartbeatConnection then
		heartbeatConnection:Disconnect()
	end

	movementActive = true
	local halfSize = Config.PLAYGROUND_SIZE / 2 - 5

	if not raycastParams then
		raycastParams = RaycastParams.new()
		raycastParams.FilterType = Enum.RaycastFilterType.Include
		raycastParams.FilterDescendantsInstances = { MapBuilder.getObstacleFolder() }
	end

	heartbeatConnection = RunService.Heartbeat:Connect(function(dt: number)
		if not movementActive then
			return
		end

		for _, baby in babies do
			if baby.collected or baby.carriedBy then
				continue
			end

			if not baby.model.PrimaryPart then
				continue
			end

			-- Direction/speed change
			if os.clock() >= baby.nextChangeTime then
				baby.direction = randomDirection()
				baby.speed = randomSpeed()
				baby.nextChangeTime = os.clock() + randomChangeInterval()
			end

			-- Move
			local currentPos = baby.model.PrimaryPart.Position
			local newX = currentPos.X + baby.direction.X * baby.speed * dt
			local newZ = currentPos.Z + baby.direction.Z * baby.speed * dt

			-- Bounce off walls
			if math.abs(newX) > halfSize then
				baby.direction = Vector3.new(-baby.direction.X, 0, baby.direction.Z)
				newX = math.clamp(newX, -halfSize, halfSize)
			end
			if math.abs(newZ) > halfSize then
				baby.direction = Vector3.new(baby.direction.X, 0, -baby.direction.Z)
				newZ = math.clamp(newZ, -halfSize, halfSize)
			end

			-- Bounce off obstacles
			local hitResult = castObstacleRays(
				Vector3.new(currentPos.X, Config.BABY_HOVER_HEIGHT, currentPos.Z),
				baby.direction
			)
			if hitResult then
				local normal = hitResult.Normal
				local normalXZ = Vector3.new(normal.X, 0, normal.Z)
				if normalXZ.Magnitude > 0.001 then
					normalXZ = normalXZ.Unit
					local d = baby.direction
					baby.direction = (d - 2 * d:Dot(normalXZ) * normalXZ).Unit
				else
					baby.direction = -baby.direction
				end
				newX = currentPos.X
				newZ = currentPos.Z
				baby.speed = randomSpeed()
			end

			-- Apply position and face direction of travel
			baby.model:PivotTo(
				CFrame.new(newX, Config.BABY_HOVER_HEIGHT, newZ)
					* CFrame.Angles(0, math.atan2(baby.direction.X, baby.direction.Z), 0)
			)
		end
	end)
end

function BabyManager.stopMovement()
	movementActive = false
	if heartbeatConnection then
		heartbeatConnection:Disconnect()
		heartbeatConnection = nil
	end
end

function BabyManager.resetBabies()
	for _, baby in babies do
		baby.collected = false
		baby.carriedBy = nil
		baby.speed = randomSpeed()
		baby.direction = randomDirection()
		baby.nextChangeTime = os.clock() + randomChangeInterval()

		-- Re-enable prompt
		if baby.model.PrimaryPart then
			local prompt = baby.model.PrimaryPart:FindFirstChild("GrabPrompt")
			if prompt then
				prompt.Enabled = true
			end
		end

		-- Move back to random position on field
		local pos = randomSpawnPosition()
		baby.model:PivotTo(CFrame.new(pos))
		baby.model.Parent = babyFolder
	end
end

function BabyManager.getBaby(babyId: string): BabyState?
	return babies[babyId]
end

function BabyManager.getBabyModel(babyId: string): Model?
	local baby = babies[babyId]
	return if baby then baby.model else nil
end

function BabyManager.markCarried(babyId: string, player: Player)
	local baby = babies[babyId]
	if baby and baby.model.PrimaryPart then
		baby.carriedBy = player
		local prompt = baby.model.PrimaryPart:FindFirstChild("GrabPrompt")
		if prompt then
			prompt.Enabled = false
		end
	end
end

function BabyManager.markDeposited(babyId: string)
	local baby = babies[babyId]
	if baby then
		baby.collected = true
		baby.carriedBy = nil
		baby.model.Parent = nil -- hide from workspace
	end
end

function BabyManager.dropBaby(babyId: string)
	local baby = babies[babyId]
	if not baby then
		return
	end

	baby.carriedBy = nil

	-- Re-enable prompt
	if baby.model.PrimaryPart then
		local prompt = baby.model.PrimaryPart:FindFirstChild("GrabPrompt")
		if prompt then
			prompt.Enabled = true
		end
	end

	-- Place back on field at random position
	local pos = randomSpawnPosition()
	baby.model:PivotTo(CFrame.new(pos))
	baby.model.Parent = babyFolder

	-- Re-anchor all parts after unwelding from player
	for _, part in baby.model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = true
		end
	end
end

function BabyManager.getActiveBabyCount(): number
	local count = 0
	for _, baby in babies do
		if not baby.collected then
			count += 1
		end
	end
	return count
end

function BabyManager.getAllBabies(): { [string]: BabyState }
	return babies
end

return BabyManager
