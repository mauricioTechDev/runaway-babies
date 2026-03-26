return table.freeze({
	-- Map
	PLAYGROUND_SIZE = 200,
	GROUND_THICKNESS = 2,
	WALL_HEIGHT = 12,
	WALL_THICKNESS = 2,

	-- Home bases
	BASE_SIZE = Vector3.new(16, 1, 16),
	BASE_COLORS = {
		"Bright red", "Bright blue", "Bright green", "Bright yellow",
		"Bright orange", "Bright violet", "Cyan", "Hot pink",
		"Lime green", "Deep orange",
	},
	BASE_OFFSET_RADIUS = 85,

	-- Babies
	BABY_COUNT = 20,
	BABY_SPEED_MIN = 12,
	BABY_SPEED_MAX = 28,
	BABY_DIRECTION_CHANGE_MIN = 0.8,
	BABY_DIRECTION_CHANGE_MAX = 2.5,
	BABY_HOVER_HEIGHT = 1.5,
	GRAB_RANGE = 8,
	GRAB_HOLD_DURATION = 0.3,
	CARRY_OFFSET = CFrame.new(0, 3, -2),

	-- Round
	MIN_PLAYERS_TO_START = 1,
	LOBBY_COUNTDOWN = 10,
	ROUND_OVER_DURATION = 8,
	ROUND_TIME_LIMIT = 180, -- 3 minutes max per round

	-- Players
	MAX_PLAYERS = 10,

	-- Audio: Background music per phase (all free, from verified Roblox partners)
	MUSIC_LOBBY_ID = "rbxassetid://93144125888665",       -- "cute baby puppy funny sweet joy" (Kitty Kids Music, 65s)
	MUSIC_COUNTDOWN_ID = "rbxassetid://9041779549",        -- "Saga Countdown" (APM, Trailer Countdown album, 102s)
	MUSIC_PLAYING_ID = "rbxassetid://1838028630",          -- "From Shy To Fly (a)" (APM, Pool Party Pop, 172s)
	MUSIC_ROUND_OVER_ID = "rbxassetid://9041955420",       -- "Nawlins Carnival Kids (a) (30)" (APM, 30s)
	MUSIC_VOLUME = 0.4,
	MUSIC_CROSSFADE_TIME = 1.0,

	-- Audio: Sound effects (all free, from verified Roblox partners)
	SFX_GRAB_ID = "rbxassetid://9117834439",               -- "Pop Airy 16" (ProSoundEffects, <1s)
	SFX_DEPOSIT_ID = "rbxassetid://9040173538",            -- "Teeny Tiny (sting)" (APM, 3s cute orchestral)
	SFX_COUNTDOWN_BEEP_ID = "rbxassetid://9113399918",     -- "Beeps Simple Multiple Variations 4" (ProSoundEffects, 1s)
	SFX_GO_ID = "rbxassetid://1842130722",                 -- "Strike Up the Band (sting)" (APM, 5s brass hit)
	SFX_WINNER_ID = "rbxassetid://1836860398",             -- "Winning Spirit" (APM, 6s victory sting)
	SFX_VOLUME = 0.6,
})
