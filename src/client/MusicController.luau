local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Config = require(ReplicatedStorage.Shared.Config)
local GameState = require(ReplicatedStorage.Shared.GameState)

local MusicController = {}

local musicSounds: { [string]: Sound } = {}
local sfxSounds: { [string]: Sound } = {}
local currentMusic: Sound? = nil
local fadeOutTween: Tween? = nil
local fadeInTween: Tween? = nil

local function createSound(name: string, soundId: string, volume: number, looped: boolean, parent: Instance): Sound
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = soundId
	sound.Volume = volume
	sound.Looped = looped
	sound.Parent = parent
	return sound
end

function MusicController.init()
	print("[MusicController] Initializing...")

	local audioFolder = Instance.new("Folder")
	audioFolder.Name = "BabyChaseAudio"
	audioFolder.Parent = SoundService

	-- Phase music (looped)
	musicSounds[GameState.LOBBY] = createSound("LobbyMusic", Config.MUSIC_LOBBY_ID, 0, true, audioFolder)
	musicSounds[GameState.COUNTDOWN] = createSound("CountdownMusic", Config.MUSIC_COUNTDOWN_ID, 0, true, audioFolder)
	musicSounds[GameState.PLAYING] = createSound("PlayingMusic", Config.MUSIC_PLAYING_ID, 0, true, audioFolder)
	musicSounds[GameState.ROUND_OVER] = createSound("RoundOverMusic", Config.MUSIC_ROUND_OVER_ID, 0, true, audioFolder)

	-- Sound effects (one-shot)
	sfxSounds.grab = createSound("GrabSfx", Config.SFX_GRAB_ID, Config.SFX_VOLUME, false, audioFolder)
	sfxSounds.deposit = createSound("DepositSfx", Config.SFX_DEPOSIT_ID, Config.SFX_VOLUME, false, audioFolder)
	sfxSounds.countdownBeep = createSound("CountdownBeepSfx", Config.SFX_COUNTDOWN_BEEP_ID, Config.SFX_VOLUME, false, audioFolder)
	sfxSounds.go = createSound("GoSfx", Config.SFX_GO_ID, Config.SFX_VOLUME, false, audioFolder)
	sfxSounds.winner = createSound("WinnerSfx", Config.SFX_WINNER_ID, Config.SFX_VOLUME, false, audioFolder)

	-- Debug: check if audio loaded
	for phase, sound in musicSounds do
		print(string.format("[MusicController] Music '%s' -> %s (IsLoaded: %s, TimeLength: %.1f)",
			phase, sound.SoundId, tostring(sound.IsLoaded), sound.TimeLength))
	end

	print("[MusicController] Init complete")
end

function MusicController.playPhaseMusic(phase: string)
	local newMusic = musicSounds[phase]
	if not newMusic then
		print("[MusicController] No music found for phase:", phase)
		return
	end

	if currentMusic == newMusic and currentMusic.IsPlaying then
		return
	end

	print(string.format("[MusicController] Switching to phase '%s' music (ID: %s, IsLoaded: %s, TimeLength: %.1f)",
		phase, newMusic.SoundId, tostring(newMusic.IsLoaded), newMusic.TimeLength))

	local fadeInfo = TweenInfo.new(Config.MUSIC_CROSSFADE_TIME, Enum.EasingStyle.Linear)

	-- Fade out current music
	if currentMusic and currentMusic.IsPlaying then
		local oldMusic = currentMusic
		if fadeOutTween then
			fadeOutTween:Cancel()
		end
		fadeOutTween = TweenService:Create(oldMusic, fadeInfo, { Volume = 0 })
		fadeOutTween:Play()
		fadeOutTween.Completed:Once(function()
			oldMusic:Stop()
		end)
	end

	-- Fade in new music
	newMusic.Volume = 0
	newMusic:Play()
	if fadeInTween then
		fadeInTween:Cancel()
	end
	fadeInTween = TweenService:Create(newMusic, fadeInfo, { Volume = Config.MUSIC_VOLUME })
	fadeInTween:Play()

	currentMusic = newMusic
end

function MusicController.playSfx(name: string)
	local sound = sfxSounds[name]
	if not sound then
		return
	end
	if sound.IsPlaying then
		sound:Stop()
	end
	sound:Play()
end

function MusicController.onPhaseChanged(phase: string, data: { [string]: any }?)
	MusicController.playPhaseMusic(phase)

	if phase == GameState.COUNTDOWN then
		local timeLeft = if data then (data :: any).timeLeft else nil
		if timeLeft and timeLeft <= 3 then
			MusicController.playSfx("countdownBeep")
		end
	elseif phase == GameState.PLAYING then
		MusicController.playSfx("go")
	elseif phase == GameState.ROUND_OVER then
		MusicController.playSfx("winner")
	end
end

function MusicController.onBabyGrabbed(playerId: number)
	if playerId == Players.LocalPlayer.UserId then
		MusicController.playSfx("grab")
	end
end

function MusicController.onBabyDeposited(playerId: number)
	if playerId == Players.LocalPlayer.UserId then
		MusicController.playSfx("deposit")
	end
end

return MusicController
