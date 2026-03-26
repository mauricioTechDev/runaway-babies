local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GameState = require(ReplicatedStorage.Shared.GameState)

local RoundUiController = {}

local player = Players.LocalPlayer
local screenGui: ScreenGui = nil
local overlay: Frame = nil
local mainText: TextLabel = nil
local subText: TextLabel = nil

function RoundUiController.init()
	screenGui = Instance.new("ScreenGui")
	screenGui.Name = "RoundUiGui"
	screenGui.ResetOnSpawn = false
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.DisplayOrder = 10
	screenGui.Parent = player.PlayerGui

	-- Full screen overlay
	overlay = Instance.new("Frame")
	overlay.Name = "Overlay"
	overlay.Size = UDim2.new(1, 0, 1, 0)
	overlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	overlay.BackgroundTransparency = 0.4
	overlay.BorderSizePixel = 0
	overlay.Visible = false
	overlay.Parent = screenGui

	-- Main text (center)
	mainText = Instance.new("TextLabel")
	mainText.Name = "MainText"
	mainText.Size = UDim2.new(0.8, 0, 0, 80)
	mainText.Position = UDim2.new(0.1, 0, 0.35, 0)
	mainText.BackgroundTransparency = 1
	mainText.TextColor3 = Color3.new(1, 1, 1)
	mainText.TextStrokeTransparency = 0
	mainText.TextScaled = true
	mainText.Font = Enum.Font.GothamBold
	mainText.Text = ""
	mainText.Parent = overlay

	-- Sub text (below main)
	subText = Instance.new("TextLabel")
	subText.Name = "SubText"
	subText.Size = UDim2.new(0.6, 0, 0, 40)
	subText.Position = UDim2.new(0.2, 0, 0.5, 0)
	subText.BackgroundTransparency = 1
	subText.TextColor3 = Color3.fromRGB(200, 200, 200)
	subText.TextStrokeTransparency = 0.5
	subText.TextScaled = true
	subText.Font = Enum.Font.Gotham
	subText.Text = ""
	subText.Parent = overlay

	-- Listen for game state changes
	local gameStateChanged = ReplicatedStorage:WaitForChild("GameStateChanged")
	gameStateChanged.OnClientEvent:Connect(function(phase: string, data: { [string]: any }?)
		RoundUiController._onPhaseChanged(phase, data)
	end)

	-- Get initial state for late joiners
	local getGameState = ReplicatedStorage:WaitForChild("GetGameState")
	local state = getGameState:InvokeServer()
	if state then
		RoundUiController._onPhaseChanged(state.phase, state.phaseData)
	end
end

function RoundUiController._onPhaseChanged(phase: string, data: { [string]: any }?)
	data = data or {}

	if phase == GameState.LOBBY then
		overlay.Visible = true
		overlay.BackgroundTransparency = 0.4
		mainText.Text = "BABY CHASE"
		subText.Text = "Waiting for players..."

	elseif phase == GameState.COUNTDOWN then
		overlay.Visible = true
		overlay.BackgroundTransparency = 0.6
		local timeLeft = if data then (data :: any).timeLeft else "?"
		mainText.Text = "Starting in " .. tostring(timeLeft) .. "..."
		subText.Text = "Get ready to chase!"

	elseif phase == GameState.PLAYING then
		-- Brief "GO!" flash then hide overlay
		overlay.Visible = true
		overlay.BackgroundTransparency = 0.7
		mainText.Text = "GO! Catch the babies!"
		subText.Text = ""
		task.delay(2, function()
			overlay.Visible = false
		end)

	elseif phase == GameState.ROUND_OVER then
		overlay.Visible = true
		overlay.BackgroundTransparency = 0.3
		local winnerName = if data then (data :: any).winnerName else "Unknown"
		local winnerScore = if data then (data :: any).winnerScore else 0
		mainText.Text = winnerName .. " wins!"
		subText.Text = winnerScore .. " babies collected!"
	end
end

return RoundUiController
