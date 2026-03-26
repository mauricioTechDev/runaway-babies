# Runaway Babies

A multiplayer Roblox game where players chase erratic babies riding toy karts around a procedurally generated playground. Grab the babies, bring them back to your base, and outscore everyone before the round ends!

[**Play Runaway Babies on Roblox**](https://www.roblox.com/share?code=6ebd99939a5ca0449665772491997cf3&type=ExperienceDetails&stamp=1774488748414)

<p align="center">
  <img src="images/game-preview.png" alt="Runaway Babies - Game Preview" width="700">
</p>

## How It Works

- **10 players** each get assigned a colored home base on a 200x200 playground
- **20 babies** zoom around on toy karts with unpredictable AI — they change speed and direction randomly, and bounce off walls and obstacles
- Walk up to a baby and use the **ProximityPrompt** to grab it, then carry it back to your base to score
- Rounds last **3 minutes** — highest score wins
- If you die or leave while carrying a baby, it drops where you were

## Features

- Server-authoritative multiplayer (no cheating)
- Procedurally generated playground with walls, obstacles, and 10 colored bases
- Baby AI with raycasted wall bouncing and randomized movement patterns
- Round system: Lobby → Countdown → Playing → Round Over
- HUD with live score tracking and carry indicator
- Phase-based background music and sound effects (grab, deposit, countdown, victory)
- Late-joiner state sync

## Tech Stack

| Tool | Purpose |
|---|---|
| **Luau** | Game scripting language |
| **Rojo 7.6.1** | Filesystem ↔ Roblox Studio sync |
| **Wally 0.3.2** | Package manager |
| **Selene** | Linter (`std = "roblox"`) |
| **Rokit** | Toolchain manager |

## Project Structure

```
src/
├── server/
│   ├── init.server.luau       # Entry point — creates RemoteEvents, boots modules
│   ├── MapBuilder.luau        # Procedural playground generation
│   ├── PlayerManager.luau     # Join/leave handling, base assignment
│   ├── ScoreManager.luau      # Leaderstats and score tracking
│   ├── BabyManager.luau       # Baby spawning and AI movement
│   ├── GrabManager.luau       # Grab, carry, deposit, and drop logic
│   └── RoundManager.luau      # Round lifecycle state machine
├── client/
│   ├── init.client.luau       # Entry point — connects to server events
│   ├── HudController.luau     # Score display and carry indicator
│   ├── RoundUiController.luau # Phase overlays (lobby, countdown, GO!, winner)
│   └── MusicController.luau   # Background music and SFX
└── shared/
    ├── Config.luau            # All tunable constants
    └── GameState.luau         # Round phase enums
```

## Getting Started

### Prerequisites

- [Roblox Studio](https://create.roblox.com/)
- [Rokit](https://github.com/rojo-rbx/rokit) (toolchain manager)

### Setup

```bash
# Install toolchain (Rojo, Wally, etc.)
rokit install

# Install dependencies
wally install

# Build the place file
rojo build -o "roblox-test.rbxlx"

# Or start live sync (connect via Rojo plugin in Studio)
rojo serve
```

### Linting

```bash
# Generate sourcemap (required by selene)
rojo sourcemap -o sourcemap.json

# Run linter
selene src/
```

## Architecture

All game state is **server-authoritative**. The server runs the round lifecycle, baby AI, grab/deposit logic, and scoring. Clients receive updates via RemoteEvents:

| RemoteEvent | Purpose |
|---|---|
| `GameStateChanged` | Round phase transitions |
| `ScoreUpdated` | Player score changes |
| `BabyGrabbed` | Baby pickup notifications |
| `BabyDeposited` | Baby deposit notifications |
| `GetGameState` | RemoteFunction for late-joiner sync |
