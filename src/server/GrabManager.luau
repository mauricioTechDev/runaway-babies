local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local GameState = require(ReplicatedStorage.Shared.GameState)

local BabyManager = require(script.Parent.BabyManager)
local PlayerManager = require(script.Parent.PlayerManager)
local ScoreManager = require(script.Parent.ScoreManager)
local MapBuilder = require(script.Parent.MapBuilder)

local GrabManager = {}

local carrying: { [Player]: string } = {} -- player -> babyId
local depositCooldown: { [Player]: boolean } = {}
local touchConnections: { RBXScriptConnection } = {}

-- Set by RoundManager
GrabManager.onAllBabiesCollected = nil :: (() -> ())?

-- Holds reference to RoundManager to check phase
GrabManager.getCurrentPhase = nil :: (() -> string)?

function GrabManager.init()
	local babyGrabbedEvent = ReplicatedStorage:WaitForChild("BabyGrabbed")
	local babyDepositedEvent = ReplicatedStorage:WaitForChild("BabyDeposited")

	-- Connect ProximityPrompt on each baby
	for _, babyState in BabyManager.getAllBabies() do
		local prompt = babyState.model.PrimaryPart:FindFirstChild("GrabPrompt")
		if prompt then
			prompt.Triggered:Connect(function(player: Player)
				GrabManager._onGrabTriggered(player, babyState.id, babyGrabbedEvent)
			end)
		end
	end

	-- Connect home base Touched events
	for i = 1, Config.MAX_PLAYERS do
		local basePart = MapBuilder.getBasePart(i)
		if basePart then
			local conn = basePart.Touched:Connect(function(otherPart: BasePart)
				GrabManager._onBaseTouched(i, otherPart, babyDepositedEvent)
			end)
			table.insert(touchConnections, conn)
		end
	end

	-- Handle player leaving while carrying
	PlayerManager.onPlayerRemoving = function(player: Player)
		GrabManager.dropBaby(player)
	end
end

function GrabManager._onGrabTriggered(player: Player, babyId: string, babyGrabbedEvent: RemoteEvent)
	-- Only allow grabs during playing phase
	if GrabManager.getCurrentPhase and GrabManager.getCurrentPhase() ~= GameState.PLAYING then
		return
	end

	-- Check if baby is available
	local babyState = BabyManager.getBaby(babyId)
	if not babyState or babyState.collected or babyState.carriedBy then
		return
	end

	-- Check if player is already carrying
	if carrying[player] then
		return
	end

	-- Check player character exists
	local character = player.Character
	if not character then
		return
	end
	local hrp = character:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return
	end

	-- Mark as carried
	carrying[player] = babyId
	BabyManager.markCarried(babyId, player)

	-- Unanchor baby parts and weld to player
	local model = babyState.model
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = false
		end
	end

	model:PivotTo(hrp.CFrame * Config.CARRY_OFFSET)

	local weld = Instance.new("WeldConstraint")
	weld.Name = "CarryWeld"
	weld.Part0 = hrp
	weld.Part1 = model.PrimaryPart
	weld.Parent = model.PrimaryPart

	-- Fire event to clients
	babyGrabbedEvent:FireAllClients(player.UserId, babyId)

	-- Listen for player death to drop baby
	local humanoid = character:FindFirstChild("Humanoid")
	if humanoid then
		humanoid.Died:Once(function()
			if carrying[player] == babyId then
				GrabManager.dropBaby(player)
			end
		end)
	end
end

function GrabManager._onBaseTouched(slotIndex: number, otherPart: BasePart, babyDepositedEvent: RemoteEvent)
	local character = otherPart.Parent
	if not character then
		return
	end

	local player = Players:GetPlayerFromCharacter(character)
	if not player then
		return
	end

	-- Only the base owner can deposit here
	if PlayerManager.getBaseSlot(player) ~= slotIndex then
		return
	end

	-- Must be carrying a baby
	local babyId = carrying[player]
	if not babyId then
		return
	end

	-- Debounce
	if depositCooldown[player] then
		return
	end
	depositCooldown[player] = true
	task.delay(0.5, function()
		depositCooldown[player] = nil
	end)

	-- Remove weld and deposit
	local model = BabyManager.getBabyModel(babyId)
	if model and model.PrimaryPart then
		local weld = model.PrimaryPart:FindFirstChild("CarryWeld")
		if weld then
			weld:Destroy()
		end
	end

	carrying[player] = nil
	BabyManager.markDeposited(babyId)
	ScoreManager.addPoint(player)

	-- Fire event to clients
	babyDepositedEvent:FireAllClients(player.UserId, babyId)

	-- Check if all babies collected
	if BabyManager.getActiveBabyCount() == 0 then
		if GrabManager.onAllBabiesCollected then
			GrabManager.onAllBabiesCollected()
		end
	end
end

function GrabManager.isCarrying(player: Player): boolean
	return carrying[player] ~= nil
end

function GrabManager.getCarriedBabyId(player: Player): string?
	return carrying[player]
end

function GrabManager.dropBaby(player: Player)
	local babyId = carrying[player]
	if not babyId then
		return
	end

	-- Remove weld
	local model = BabyManager.getBabyModel(babyId)
	if model and model.PrimaryPart then
		local weld = model.PrimaryPart:FindFirstChild("CarryWeld")
		if weld then
			weld:Destroy()
		end
	end

	carrying[player] = nil
	BabyManager.dropBaby(babyId)
end

function GrabManager.reset()
	-- Collect players first to avoid mutating table while iterating
	local playersToRelease = {}
	for carryingPlayer, _ in carrying do
		table.insert(playersToRelease, carryingPlayer)
	end
	for _, carryingPlayer in playersToRelease do
		GrabManager.dropBaby(carryingPlayer)
	end
	carrying = {}
	depositCooldown = {}
end

return GrabManager
