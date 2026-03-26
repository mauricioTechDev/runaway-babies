# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

Roblox game project using Rojo for file syncing between the filesystem and Roblox Studio. Written in Luau.

## Toolchain (managed via Rokit)

- **Rojo 7.6.1** — syncs filesystem code into Roblox Studio
- **Wally 0.3.2** — package manager (registry: UpliftGames/wally-index)
- **wally-package-types 1.6.2** — generates type definitions for Wally packages
- **Selene** — linter (configured with `std = "roblox"`)

## Common Commands

```bash
# Install toolchain
rokit install

# Build place file
rojo build -o "roblox-test.rbxlx"

# Start live sync server (connect from Rojo plugin in Studio)
rojo serve

# Install Wally dependencies
wally install

# Generate sourcemap (needed for selene and wally-package-types)
rojo sourcemap -o sourcemap.json

# Lint
selene src/
```

## Architecture

Rojo project structure maps filesystem directories to Roblox services (defined in `default.project.json`):

| Directory | Roblox Location | Runs On |
|---|---|---|
| `src/server/` | ServerScriptService.Server | Server only |
| `src/client/` | StarterPlayer.StarterPlayerScripts.Client | Client only |
| `src/shared/` | ReplicatedStorage.Shared | Both (imported by server/client) |

Entry points use Rojo naming conventions: `init.server.luau` (server script), `init.client.luau` (local script), and plain `.luau` files are module scripts.

## Game: Baby Chase

Multiplayer game where players chase erratic babies riding toy cars around a playground. Server-authoritative — all game state lives on the server.

### Server Modules (src/server/)
- **init.server.luau** — Creates RemoteEvents, boots all modules in dependency order
- **MapBuilder** — Procedurally generates playground (200x200), walls, obstacles, 10 colored home bases
- **PlayerManager** — Player join/leave, base slot assignment, spawn teleport
- **ScoreManager** — Tracks scores, manages `leaderstats` IntValues
- **BabyManager** — Spawns 20 babies, runs AI movement via `Heartbeat` (random direction/speed, wall bouncing)
- **GrabManager** — ProximityPrompt grab, WeldConstraint carry, Touched deposit, death/leave drop
- **RoundManager** — Lobby → Countdown → Playing → RoundOver lifecycle loop

### Client Modules (src/client/)
- **HudController** — Score display, carry indicator
- **RoundUiController** — Phase overlays (lobby, countdown, GO!, winner announcement)

### Shared (src/shared/)
- **Config** — All tunable constants (speeds, sizes, colors, counts)
- **GameState** — Round phase enums

### Communication
RemoteEvents in ReplicatedStorage: `GameStateChanged`, `ScoreUpdated`, `BabyGrabbed`, `BabyDeposited`. RemoteFunction: `GetGameState` (late-joiner sync). No client→server events needed — ProximityPrompt fires server-side.
