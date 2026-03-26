local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)

local MapBuilder = require(script.Parent.MapBuilder)

local PlayerManager = {}

local slotToPlayer: { [number]: Player? } = {}
local playerToSlot: { [Player]: number } = {}

-- Callbacks set by other modules
PlayerManager.onPlayerRemoving = nil :: ((player: Player) -> ())?

function PlayerManager.init()
	Players.PlayerAdded:Connect(function(player)
		PlayerManager._onPlayerAdded(player)
	end)

	Players.PlayerRemoving:Connect(function(player)
		PlayerManager._onPlayerRemoving(player)
	end)

	-- Handle players already in game (studio testing)
	for _, player in Players:GetPlayers() do
		PlayerManager._onPlayerAdded(player)
	end
end

function PlayerManager._onPlayerAdded(player: Player)
	-- Assign a base slot
	local slot = PlayerManager._assignSlot(player)
	if not slot then
		warn("No available base slot for " .. player.Name)
		return
	end

	-- Label the base
	MapBuilder.setBaseLabel(slot, player.DisplayName)

	-- Teleport to base on each spawn
	player.CharacterAdded:Connect(function(character)
		local humanoidRootPart = character:WaitForChild("HumanoidRootPart", 5)
		if humanoidRootPart then
			humanoidRootPart.CFrame = MapBuilder.getBasePosition(slot)
		end
	end)

	-- If character already exists (unlikely but safe)
	if player.Character then
		local hrp = player.Character:FindFirstChild("HumanoidRootPart")
		if hrp then
			hrp.CFrame = MapBuilder.getBasePosition(slot)
		end
	end
end

function PlayerManager._onPlayerRemoving(player: Player)
	-- Notify other modules (GrabManager sets this)
	if PlayerManager.onPlayerRemoving then
		PlayerManager.onPlayerRemoving(player)
	end

	-- Free slot
	local slot = playerToSlot[player]
	if slot then
		slotToPlayer[slot] = nil
		playerToSlot[player] = nil
		MapBuilder.setBaseLabel(slot, "")
	end
end

function PlayerManager._assignSlot(player: Player): number?
	for i = 1, Config.MAX_PLAYERS do
		if slotToPlayer[i] == nil then
			slotToPlayer[i] = player
			playerToSlot[player] = i
			return i
		end
	end
	return nil
end

function PlayerManager.getBaseSlot(player: Player): number?
	return playerToSlot[player]
end

function PlayerManager.getPlayerBySlot(slot: number): Player?
	return slotToPlayer[slot]
end

function PlayerManager.getPlayerCount(): number
	return #Players:GetPlayers()
end

return PlayerManager
