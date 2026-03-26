local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ScoreManager = {}

local scores: { [number]: number } = {} -- userId -> score

local scoreUpdatedEvent: RemoteEvent = nil

function ScoreManager.init()
	scoreUpdatedEvent = ReplicatedStorage:WaitForChild("ScoreUpdated")

	-- Set up leaderstats for existing and new players
	Players.PlayerAdded:Connect(function(player)
		ScoreManager._setupLeaderstats(player)
	end)
	for _, player in Players:GetPlayers() do
		ScoreManager._setupLeaderstats(player)
	end

	Players.PlayerRemoving:Connect(function(player)
		scores[player.UserId] = nil
	end)
end

function ScoreManager._setupLeaderstats(player: Player)
	if player:FindFirstChild("leaderstats") then
		return
	end

	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	leaderstats.Parent = player

	local babies = Instance.new("IntValue")
	babies.Name = "Babies"
	babies.Value = 0
	babies.Parent = leaderstats

	scores[player.UserId] = 0
end

function ScoreManager.addPoint(player: Player)
	local userId = player.UserId
	scores[userId] = (scores[userId] or 0) + 1

	-- Update leaderstats
	local leaderstats = player:FindFirstChild("leaderstats")
	if leaderstats then
		local babies = leaderstats:FindFirstChild("Babies")
		if babies then
			babies.Value = scores[userId]
		end
	end

	-- Broadcast to all clients
	scoreUpdatedEvent:FireAllClients(scores)
end

function ScoreManager.getScores(): { [number]: number }
	return scores
end

function ScoreManager.getScore(player: Player): number
	return scores[player.UserId] or 0
end

function ScoreManager.resetScores()
	for userId in scores do
		scores[userId] = 0
	end

	-- Reset leaderstats
	for _, player in Players:GetPlayers() do
		local leaderstats = player:FindFirstChild("leaderstats")
		if leaderstats then
			local babies = leaderstats:FindFirstChild("Babies")
			if babies then
				babies.Value = 0
			end
		end
	end

	scoreUpdatedEvent:FireAllClients(scores)
end

function ScoreManager.getWinner(): (Player?, number)
	local bestPlayer: Player? = nil
	local bestScore = 0

	for _, player in Players:GetPlayers() do
		local score = scores[player.UserId] or 0
		if score > bestScore then
			bestScore = score
			bestPlayer = player
		end
	end

	return bestPlayer, bestScore
end

return ScoreManager
