local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local GameState = require(ReplicatedStorage.Shared.GameState)

local BabyManager = require(script.Parent.BabyManager)
local GrabManager = require(script.Parent.GrabManager)
local ScoreManager = require(script.Parent.ScoreManager)
local PlayerManager = require(script.Parent.PlayerManager)

local RoundManager = {}

local currentPhase: string = GameState.LOBBY
local currentPhaseData: { [string]: any }? = nil
local gameStateChangedEvent: RemoteEvent = nil
local roundOverSignal = Instance.new("BindableEvent")

function RoundManager.init()
	gameStateChangedEvent = ReplicatedStorage:WaitForChild("GameStateChanged")

	-- Let GrabManager check current phase
	GrabManager.getCurrentPhase = function()
		return currentPhase
	end

	-- Let GrabManager signal round end
	GrabManager.onAllBabiesCollected = function()
		roundOverSignal:Fire()
	end

	-- Set up GetGameState for late joiners
	local getGameState = ReplicatedStorage:WaitForChild("GetGameState")
	getGameState.OnServerInvoke = function(_player)
		return {
			phase = currentPhase,
			phaseData = currentPhaseData,
			scores = ScoreManager.getScores(),
		}
	end

	-- Start the game loop
	task.spawn(RoundManager._gameLoop)
end

function RoundManager._setPhase(phase: string, data: { [string]: any }?)
	currentPhase = phase
	currentPhaseData = data
	gameStateChangedEvent:FireAllClients(phase, data)
end

function RoundManager._gameLoop()
	while true do
		-- LOBBY: wait for enough players
		RoundManager._setPhase(GameState.LOBBY)
		while PlayerManager.getPlayerCount() < Config.MIN_PLAYERS_TO_START do
			task.wait(1)
		end

		-- COUNTDOWN
		local countdownCancelled = false
		for i = Config.LOBBY_COUNTDOWN, 1, -1 do
			RoundManager._setPhase(GameState.COUNTDOWN, { timeLeft = i })
			task.wait(1)

			-- If players drop below minimum, cancel countdown
			if PlayerManager.getPlayerCount() < Config.MIN_PLAYERS_TO_START then
				countdownCancelled = true
				break
			end
		end

		if countdownCancelled then
			continue
		end

		-- PLAYING: start the round
		GrabManager.reset()
		ScoreManager.resetScores()
		BabyManager.resetBabies()
		BabyManager.startMovement()
		RoundManager._setPhase(GameState.PLAYING)

		-- Wait for all babies collected OR time limit
		local roundEnded = false
		local timerThread = task.spawn(function()
			task.wait(Config.ROUND_TIME_LIMIT)
			if not roundEnded then
				roundEnded = true
				roundOverSignal:Fire()
			end
		end)

		roundOverSignal.Event:Wait()
		roundEnded = true
		if coroutine.status(timerThread) ~= "dead" then
			task.cancel(timerThread)
		end

		-- ROUND OVER
		BabyManager.stopMovement()
		GrabManager.reset()
		local winner, winnerScore = ScoreManager.getWinner()
		local winnerName = if winner then winner.DisplayName else "Nobody"

		RoundManager._setPhase(GameState.ROUND_OVER, {
			winnerName = winnerName,
			winnerScore = winnerScore,
			scores = ScoreManager.getScores(),
		})

		task.wait(Config.ROUND_OVER_DURATION)
	end
end

function RoundManager.getCurrentPhase(): string
	return currentPhase
end

return RoundManager
