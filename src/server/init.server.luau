local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Create RemoteEvents before any module tries to use them
local function createRemoteEvent(name: string): RemoteEvent
	local event = Instance.new("RemoteEvent")
	event.Name = name
	event.Parent = ReplicatedStorage
	return event
end

local function createRemoteFunction(name: string): RemoteFunction
	local func = Instance.new("RemoteFunction")
	func.Name = name
	func.Parent = ReplicatedStorage
	return func
end

createRemoteEvent("GameStateChanged")
createRemoteEvent("ScoreUpdated")
createRemoteEvent("BabyGrabbed")
createRemoteEvent("BabyDeposited")
createRemoteFunction("GetGameState")

-- Boot server modules in dependency order
local MapBuilder = require(script.MapBuilder)
local PlayerManager = require(script.PlayerManager)
local ScoreManager = require(script.ScoreManager)
local BabyManager = require(script.BabyManager)
local GrabManager = require(script.GrabManager)
local RoundManager = require(script.RoundManager)

MapBuilder.build()
PlayerManager.init()
ScoreManager.init()
BabyManager.init()
GrabManager.init()
RoundManager.init()

print("[BabyChase] Server started!")
