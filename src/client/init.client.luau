local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Wait for server to create RemoteEvents before booting
ReplicatedStorage:WaitForChild("GameStateChanged")

local HudController = require(script.HudController)
local RoundUiController = require(script.RoundUiController)
local MusicController = require(script.MusicController)

HudController.init()
RoundUiController.init()
MusicController.init()

-- Reset HUD on new round + drive music/SFX
local GameState = require(ReplicatedStorage.Shared.GameState)
local gameStateChanged = ReplicatedStorage:WaitForChild("GameStateChanged")
gameStateChanged.OnClientEvent:Connect(function(phase: string, data: { [string]: any }?)
	if phase == GameState.PLAYING then
		HudController.resetScore()
	end
	MusicController.onPhaseChanged(phase, data)
end)

-- SFX for grab/deposit events
local babyGrabbed = ReplicatedStorage:WaitForChild("BabyGrabbed")
babyGrabbed.OnClientEvent:Connect(function(playerId: number, _babyId: string)
	MusicController.onBabyGrabbed(playerId)
end)

local babyDeposited = ReplicatedStorage:WaitForChild("BabyDeposited")
babyDeposited.OnClientEvent:Connect(function(playerId: number, _babyId: string)
	MusicController.onBabyDeposited(playerId)
end)

-- Sync music for late joiners
local getGameState = ReplicatedStorage:WaitForChild("GetGameState")
local state = getGameState:InvokeServer()
if state then
	MusicController.onPhaseChanged(state.phase, state.phaseData)
end

print("[BabyChase] Client started!")
