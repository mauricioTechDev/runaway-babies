local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)

local MapBuilder = {}

local baseParts: { [number]: BasePart } = {}
local baseLabels: { [number]: TextLabel } = {}
local mapFolder: Folder = nil
local obstacleFolder: Folder = nil

local function makePart(props: { [string]: any }): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in props do
		(part :: any)[key] = value
	end
	part.Parent = mapFolder
	return part
end

function MapBuilder.build(): Folder
	mapFolder = Instance.new("Folder")
	mapFolder.Name = "Playground"

	-- Remove default baseplate to prevent Z-fighting
	local baseplate = workspace:FindFirstChild("Baseplate")
	if baseplate then
		baseplate:Destroy()
	end

	-- Ground
	makePart({
		Name = "Ground",
		Size = Vector3.new(Config.PLAYGROUND_SIZE, Config.GROUND_THICKNESS, Config.PLAYGROUND_SIZE),
		Position = Vector3.new(0, -Config.GROUND_THICKNESS / 2, 0),
		BrickColor = BrickColor.new("Bright green"),
		Material = Enum.Material.Grass,
	})

	-- Walls
	local half = Config.PLAYGROUND_SIZE / 2
	local wh = Config.WALL_HEIGHT
	local wt = Config.WALL_THICKNESS

	-- North wall
	makePart({
		Name = "WallNorth",
		Size = Vector3.new(Config.PLAYGROUND_SIZE + wt * 2, wh, wt),
		Position = Vector3.new(0, wh / 2, -half - wt / 2),
		BrickColor = BrickColor.new("Medium stone grey"),
		Material = Enum.Material.Concrete,
		Transparency = 0.5,
	})
	-- South wall
	makePart({
		Name = "WallSouth",
		Size = Vector3.new(Config.PLAYGROUND_SIZE + wt * 2, wh, wt),
		Position = Vector3.new(0, wh / 2, half + wt / 2),
		BrickColor = BrickColor.new("Medium stone grey"),
		Material = Enum.Material.Concrete,
		Transparency = 0.5,
	})
	-- East wall
	makePart({
		Name = "WallEast",
		Size = Vector3.new(wt, wh, Config.PLAYGROUND_SIZE),
		Position = Vector3.new(half + wt / 2, wh / 2, 0),
		BrickColor = BrickColor.new("Medium stone grey"),
		Material = Enum.Material.Concrete,
		Transparency = 0.5,
	})
	-- West wall
	makePart({
		Name = "WallWest",
		Size = Vector3.new(wt, wh, Config.PLAYGROUND_SIZE),
		Position = Vector3.new(-half - wt / 2, wh / 2, 0),
		BrickColor = BrickColor.new("Medium stone grey"),
		Material = Enum.Material.Concrete,
		Transparency = 0.5,
	})

	-- Obstacles
	obstacleFolder = Instance.new("Folder")
	obstacleFolder.Name = "Obstacles"
	obstacleFolder.Parent = mapFolder

	local obstacles = {
		{ name = "Ramp1", size = Vector3.new(12, 4, 12), pos = Vector3.new(30, 2, 30), color = "Medium stone grey", shape = "Wedge" },
		{ name = "Ramp2", size = Vector3.new(12, 4, 12), pos = Vector3.new(-40, 2, -20), color = "Medium stone grey", shape = "Wedge" },
		{ name = "Pillar1", size = Vector3.new(4, 10, 4), pos = Vector3.new(-20, 5, 40), color = "Dark stone grey", shape = "Cylinder" },
		{ name = "Pillar2", size = Vector3.new(4, 10, 4), pos = Vector3.new(50, 5, -30), color = "Dark stone grey", shape = "Cylinder" },
		{ name = "Pillar3", size = Vector3.new(4, 10, 4), pos = Vector3.new(10, 5, -50), color = "Dark stone grey", shape = "Cylinder" },
		{ name = "Block1", size = Vector3.new(16, 6, 8), pos = Vector3.new(-50, 3, 50), color = "Nougat", shape = "Block" },
		{ name = "Block2", size = Vector3.new(8, 6, 16), pos = Vector3.new(60, 3, 10), color = "Nougat", shape = "Block" },
		{ name = "Block3", size = Vector3.new(20, 3, 6), pos = Vector3.new(0, 1.5, -70), color = "Nougat", shape = "Block" },
		{ name = "Tunnel1", size = Vector3.new(10, 8, 20), pos = Vector3.new(-60, 4, -50), color = "Brick yellow", shape = "Block" },
		{ name = "Ramp3", size = Vector3.new(10, 3, 10), pos = Vector3.new(40, 1.5, 60), color = "Medium stone grey", shape = "Wedge" },
	}

	for _, obs in obstacles do
		if obs.shape == "Wedge" then
			local wedge = Instance.new("WedgePart")
			wedge.Anchored = true
			wedge.Name = obs.name
			wedge.Size = obs.size
			wedge.Position = obs.pos
			wedge.BrickColor = BrickColor.new(obs.color)
			wedge.Material = Enum.Material.Concrete
			wedge.TopSurface = Enum.SurfaceType.Smooth
			wedge.BottomSurface = Enum.SurfaceType.Smooth
			wedge.Parent = obstacleFolder
		else
			local part = Instance.new("Part")
			part.Anchored = true
			part.TopSurface = Enum.SurfaceType.Smooth
			part.BottomSurface = Enum.SurfaceType.Smooth
			part.Name = obs.name
			part.Size = obs.size
			part.Position = obs.pos
			part.BrickColor = BrickColor.new(obs.color)
			part.Material = Enum.Material.Concrete
			if obs.shape == "Cylinder" then
				part.Shape = Enum.PartType.Cylinder
			end
			part.Parent = obstacleFolder
		end
	end

	-- Home bases
	for i = 1, Config.MAX_PLAYERS do
		local angle = (i - 1) * (2 * math.pi / Config.MAX_PLAYERS)
		local x = Config.BASE_OFFSET_RADIUS * math.cos(angle)
		local z = Config.BASE_OFFSET_RADIUS * math.sin(angle)

		local base = makePart({
			Name = "HomeBase_" .. i,
			Size = Config.BASE_SIZE,
			Position = Vector3.new(x, 0.5, z),
			BrickColor = BrickColor.new(Config.BASE_COLORS[i]),
			Material = Enum.Material.SmoothPlastic,
		})

		-- Label above base
		local billboard = Instance.new("BillboardGui")
		billboard.Name = "BaseLabel"
		billboard.Size = UDim2.new(0, 200, 0, 50)
		billboard.StudsOffset = Vector3.new(0, 5, 0)
		billboard.AlwaysOnTop = true
		billboard.Parent = base

		local label = Instance.new("TextLabel")
		label.Name = "PlayerName"
		label.Size = UDim2.new(1, 0, 1, 0)
		label.BackgroundTransparency = 1
		label.TextColor3 = Color3.new(1, 1, 1)
		label.TextStrokeTransparency = 0.5
		label.TextScaled = true
		label.Font = Enum.Font.GothamBold
		label.Text = ""
		label.Parent = billboard

		baseParts[i] = base
		baseLabels[i] = label
	end

	mapFolder.Parent = workspace
	return mapFolder
end

function MapBuilder.getObstacleFolder(): Folder
	return obstacleFolder
end

function MapBuilder.getBasePosition(slotIndex: number): CFrame
	local angle = (slotIndex - 1) * (2 * math.pi / Config.MAX_PLAYERS)
	local x = Config.BASE_OFFSET_RADIUS * math.cos(angle)
	local z = Config.BASE_OFFSET_RADIUS * math.sin(angle)
	return CFrame.new(x, 3, z)
end

function MapBuilder.getBasePart(slotIndex: number): BasePart?
	return baseParts[slotIndex]
end

function MapBuilder.setBaseLabel(slotIndex: number, text: string)
	local label = baseLabels[slotIndex]
	if label then
		label.Text = text
	end
end

return MapBuilder
