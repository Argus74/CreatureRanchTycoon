# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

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
