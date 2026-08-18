# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.
This is a Roblox project. **Rojo syncs code from `src/` into Studio.**
The filesystem is the single source of truth for all code.

The Roblox Studio MCP server is ALSO connected. It edits the live Studio
data model directly, and those edits are NOT written back to disk — so any
MCP edit to a Rojo-managed script is invisible to git and gets overwritten
the next time Rojo syncs. Respect the boundary below.

All coding tasks should be delegated to an Opus 4.8 subagent. All design/
architecture tasks should be delegated to Fable 5.

## The boundary (most important section)

**Code → files only.** Every Script / LocalScript / ModuleScript belongs to
Rojo. When asked to write or change code:

- Edit `.luau` files under `src/` using your file-editing tools.
- Let Rojo carry the change into Studio. Do NOT apply it in Studio yourself.
- NEVER use the MCP `multi_edit` (or any script-writing) tool on instances
  inside the Rojo-synced folders:
    - `ServerScriptService.Server`
    - `ReplicatedStorage.Shared`
    - `StarterPlayer.StarterPlayerScripts.Client`
- Reading via `script_read` / `script_grep` / `script_search` is fine.
  Reading is safe; writing into a synced container is not.

**Runtime / place content → MCP only.** Use the MCP tools for things that
have no representation in `src/`:

- Exploring the data model (`search_game_tree`, `inspect_instance`,
  `explore_subagent`).
- Running throwaway/experimental Luau (`execute_luau`).
- Playtesting and inspection (`start_stop_play`, `console_output`,
  `screen_capture`, `playtest_subagent`, input simulation).
- Generating assets (`generate_mesh`, `generate_material`,
  `generate_procedural_model`, `insert_from_creator_store`).
- Building / arranging Workspace geometry.

**Quick test for which tool to use:** Should this change survive a Rojo
reconnect and live in git? → it's a FILE edit. Is it runtime, visual,
experimental, or asset generation? → it's MCP.

## Source layout

| Folder        | Syncs to                                      | Holds                  |
| ------------- | --------------------------------------------- | ---------------------- |
| `src/server`  | `ServerScriptService.Server`                  | server Scripts/modules |
| `src/client`  | `StarterPlayer.StarterPlayerScripts.Client`   | client LocalScripts    |
| `src/shared`  | `ReplicatedStorage.Shared`                    | shared ModuleScripts   |
| `src/shared/Config` | `ReplicatedStorage.Shared.Config`        | data-driven config ModuleScripts (`CreatureConfig`, `RarityConfig`, etc.) |

Note: Workspace is deliberately NOT in the Rojo project tree. That's the
space MCP works in freely without Rojo trying to overwrite it.

## File naming (Rojo conventions)

- `*.server.luau`  → Script
- `*.client.luau`  → LocalScript
- `*.luau`         → ModuleScript
- `init.luau` in a folder makes that folder become the script itself.

## Workflow reminders

- Keep `rojo serve` running and connected in Studio while coding.
- After generating assets or building geometry via MCP, SAVE the place
  (File → Save) — those instances live in the `.rbxl`, not in `src/`.

## Project

Creature Ranch Tycoon is a Roblox game built with [Rojo](https://rojo.space/). It is currently a fresh skeleton — `src/` contains only placeholder "Hello world" scripts. The real design intent lives in `docs/Creature_Ranch_Tycoon_GDD.md`; read it before implementing gameplay systems, since most architectural decisions (data model, server authority rules, economy) are specified there rather than in code yet.

## Commands

Toolchain is managed by [Aftman](https://github.com/LPGhatguy/aftman) (`aftman.toml` pins `rojo@7.6.1`). Run `aftman install` once to fetch Rojo.

- Build a place file: `rojo build -o "CreatureRanchTycoon.rbxlx"`
- Serve for live-sync with Roblox Studio: `rojo serve`

There is no test suite, linter, or CI configured yet.

## Architecture

`default.project.json` maps the Rojo source tree to the Roblox DataModel:

- `src/shared` → `ReplicatedStorage/Shared` — code/modules visible to both client and server.
- `src/server` → `ServerScriptService/Server` — server-only logic.
- `src/client` → `StarterPlayer/StarterPlayerScripts/Client` — client-only logic.

When adding new modules, place them under the matching `src/` subtree so Rojo syncs them to the correct DataModel location; don't hand-edit the DataModel tree itself.

### Design constraints from the GDD that affect implementation

These are non-negotiable architectural requirements called out in `docs/Creature_Ranch_Tycoon_GDD.md` §13 ("Technical Architecture"), and should shape how server/client code is split as the game is built:

- **Server authority is absolute.** All currency, production, and hatch logic must run server-side. The client only sends *intents* (e.g. "assign creature X to station Y") via RemoteEvents/Functions — never trust client-reported amounts or state.
- **Validate every remote call**: ownership of the creature/station, rate limits, sanity of the requested action.
- **Persistence** should use a session-locked datastore wrapper (e.g. ProfileService) to prevent item loss/duplication — described as the first line of defense against economy-breaking dupe exploits.
- **Production is computed on a server tick** (every 1–3s) for online players, clamped to a storage cap (the "Silo"). Offline earnings are calculated on rejoin from `(now − LastOffline)` against the player's production rate, clamped to an offline cap.
- **Data-driven content**: creatures, stations, and expeditions are meant to be config entries, not hardcoded — the goal is that a designer can add a creature/expedition without an engineer touching code.
- **Trading is explicitly deferred** post-launch and must not be implemented until duplication exploits are ruled out (§10).

Sketch of the intended player profile schema (§13), useful as a starting point when building persistence/data modules:

```
Profile = {
  Currencies = { Berries, Essence, Coins },
  Creatures  = { [uid] = { species, rarity, traitState } },
  Stations   = { [stationId] = { tier, assignedCreatures = {} } },
  Rebirths   = number,
  PrestigeMult = number,
  DailyStreak = { lastClaim, day },
  Expeditions = { active = {...} },
  UnlockedZones = {},
  LastOffline = timestamp
}
```

### Core game loop (for context when naming/structuring systems)

Production is a chain, not parallel meters: `Foragers → Berries → Refinery → Essence → Hatchery/Upgrades`, and separately `Merchants sell goods → Coins`. The five stations are Hatchery, Pasture, Refinery, Market, and Silo (storage cap). See GDD §3 and §6 for full details before naming modules/services related to these systems.