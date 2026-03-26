local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HudController = {}

local player = Players.LocalPlayer
local screenGui: ScreenGui = nil
local scoreLabel: TextLabel = nil
local carryLabel: TextLabel = nil

function HudController.init()
	screenGui = Instance.new("ScreenGui")
	screenGui.Name = "HudGui"
	screenGui.ResetOnSpawn = false
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.Parent = player.PlayerGui

	-- Score display (top center)
	scoreLabel = Instance.new("TextLabel")
	scoreLabel.Name = "ScoreLabel"
	scoreLabel.Size = UDim2.new(0, 300, 0, 50)
	scoreLabel.Position = UDim2.new(0.5, -150, 0, 10)
	scoreLabel.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	scoreLabel.BackgroundTransparency = 0.5
	scoreLabel.TextColor3 = Color3.new(1, 1, 1)
	scoreLabel.TextScaled = true
	scoreLabel.Font = Enum.Font.GothamBold
	scoreLabel.Text = "Babies: 0"
	scoreLabel.Parent = screenGui

	local scoreCorner = Instance.new("UICorner")
	scoreCorner.CornerRadius = UDim.new(0, 8)
	scoreCorner.Parent = scoreLabel

	-- Carry indicator (bottom center)
	carryLabel = Instance.new("TextLabel")
	carryLabel.Name = "CarryLabel"
	carryLabel.Size = UDim2.new(0, 300, 0, 40)
	carryLabel.Position = UDim2.new(0.5, -150, 1, -60)
	carryLabel.BackgroundColor3 = Color3.fromRGB(255, 200, 0)
	carryLabel.BackgroundTransparency = 0.3
	carryLabel.TextColor3 = Color3.fromRGB(50, 30, 0)
	carryLabel.TextScaled = true
	carryLabel.Font = Enum.Font.GothamBold
	carryLabel.Text = ""
	carryLabel.Visible = false
	carryLabel.Parent = screenGui

	local carryCorner = Instance.new("UICorner")
	carryCorner.CornerRadius = UDim.new(0, 8)
	carryCorner.Parent = carryLabel

	-- Listen for score updates
	local scoreUpdated = ReplicatedStorage:WaitForChild("ScoreUpdated")
	scoreUpdated.OnClientEvent:Connect(function(scores: { [string]: number })
		-- RemoteEvent serialization converts numeric keys to strings
		local myScore = scores[tostring(player.UserId)] or 0
		scoreLabel.Text = "Babies: " .. myScore
	end)

	-- Listen for grab/deposit events for carry indicator
	local babyGrabbed = ReplicatedStorage:WaitForChild("BabyGrabbed")
	babyGrabbed.OnClientEvent:Connect(function(playerId: number, babyId: string)
		if playerId == player.UserId then
			carryLabel.Text = "Carrying Baby #" .. babyId .. "!"
			carryLabel.Visible = true
		end
	end)

	local babyDeposited = ReplicatedStorage:WaitForChild("BabyDeposited")
	babyDeposited.OnClientEvent:Connect(function(playerId: number, _babyId: string)
		if playerId == player.UserId then
			carryLabel.Visible = false
		end
	end)
end

function HudController.resetScore()
	if scoreLabel then
		scoreLabel.Text = "Babies: 0"
	end
	if carryLabel then
		carryLabel.Visible = false
	end
end

return HudController
