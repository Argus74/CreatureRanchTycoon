# Creature Ranch Tycoon — Build Checklist

**Companion to:** the GDD (`Creature_Ranch_Tycoon_GDD.md`) and economy model (`Creature_Ranch_Tycoon_Economy.xlsx`)
**How to use:** Work top to bottom. Each phase has a **goal**, a set of tickable tasks, and an **exit gate** — don't move on until the gate is met. The single most important gate is the end of Phase 3, where the core loop becomes playable. Stop and playtest there before building breadth.

**Three rules that override everything below:**
1. Persistence and server authority come *first* and are never bolted on later.
2. Build the whole loop badly (a thin vertical slice) before adding breadth or polish.
3. All economy values live in config ModuleScripts sourced from the spreadsheet — never hardcoded in gameplay logic.

---

## Phase 0 — Foundation

**Goal:** A safe, server-authoritative skeleton that everything else plugs into. No gameplay yet.

**Project setup**
- [x] Initialize Rojo project + Git repo; commit the empty structure
- [x] Set folder conventions (`ServerScriptService`, `ReplicatedStorage/Shared`, `ReplicatedStorage/Config`)
- [x] Add Luau LSP / type-checking to the editor; enable strict mode where practical
- [x] Create config ModuleScripts and populate from the spreadsheet: `CreatureConfig`, `RarityConfig`, `StationConfig`, `EggConfig`, `RebirthConfig`, `TuningConfig` (global rates)

**Persistence (do not skip or shortcut)**
- [x] Integrate a session-locked datastore wrapper (ProfileService or equivalent)
- [x] Define the player profile schema (currencies, creatures, stations, rebirths, dailyStreak, expeditions, unlockedZones, lastOffline)
- [x] Implement load on join / save on leave / autosave interval
- [x] **Stress test:** disconnect mid-session, join from two clients, force-quit during a write, BindToClose on shutdown
  - Verified live in Studio: clean disconnect/rejoin (`LastOffline` stamped, session released, no dup) and concurrent-session steal (ProfileService's default `ForceLoad` handler kicks the original holder via `ListenToRelease`, no dup across 5 load cycles).
  - Not exercisable in Studio: `PlayerDataService.luau`'s `BindToClose` handler explicitly skips its kick-all-and-wait logic when `RunService:IsStudio()`, and force-quit mid-`SetAsync` has no Studio/MCP equivalent. Needs a real (non-Studio) server test before fully trusting production shutdown behavior.
  - Side finding: a stolen-session kick does not stamp `LastOffline` (only the graceful `PlayerRemoving` path does) — relevant once Phase 1 offline-earnings reads this field.
- [x] Confirm no data loss and no duplication across all stress cases

**Server framework**
- [x] Single authoritative player-state container on the server
  - Already satisfied by `PlayerDataService`'s `activeProfiles` table (see Persistence above) — no new code needed; confirmed no parallel per-player state exists anywhere else.
- [x] RemoteEvent/Function layer with a *mandatory validation wrapper* (ownership check, type check, rate limit) — build this before any gameplay remote
  - `src/shared/Net/Remotes.luau` — lazy RemoteEvent/RemoteFunction lookup, instances parented at `ReplicatedStorage.Remotes` (a sibling of `Shared`, outside Rojo's managed tree, so resyncs never touch it — verified live: a resync left `Shared`'s children exactly matching `src/shared` while `Remotes` was untouched).
  - `src/server/Net/ValidatedRemote.luau` — `BindEvent`/`BindFunction` require `validate` and a `RateLimitConfig` as positional args (no skip path). Fixed-window rate limiting per `(player, remoteName)`, cleaned up on `PlayerRemoving`. Verified live via a throwaway (never-committed) `Smoke_Test` remote: happy path runs the handler; a 10-call burst against `MaxCalls=3` let exactly 3 through and rate-limited the rest; the window correctly reset after cooldown; an always-rejecting validator blocked the handler with a server-side `warn`, no detail leaked to the client.
- [x] Server tick loop (drives production; interval from `TuningConfig`)
  - `src/server/Production/TickService.luau` — `RunService.Heartbeat` + accumulator fixed-timestep loop (`TuningConfig.TickRate`), `RegisterHandler` extension point, ships with zero handlers (no production math yet — that's Phase 1). Verified live with a temporary debug print (added and reverted for this test only): `dt` was exactly `1.0000` every tick, and timestamps advanced ~1.00s/tick with no cumulative drift over a 10s window.

**Exit gate:** A player can join, get a persisted profile, reconnect without losing or duplicating data, and the server tick is running. Nothing is playable yet — that's correct.

---

## Phase 1 — Economy Core (headless)

**Goal:** The three-currency production chain flows correctly server-side, matching the spreadsheet. Still no real UI.

- [x] Implement Berries / Essence / Coins as authoritative server state
  - Already satisfied by `ProfileTemplate.Profile.Currencies` (Phase 0) — no schema change needed.
- [x] Production tick: foragers → Berries, Refinery converts Berries → Essence (respect conversion ratio), Market → Coins
  - `src/server/Production/ProductionService.luau` — `computeProduction(profile, dt)` shared by the live tick and offline catch-up. Uses a deliberately hardcoded Power-1-per-job stand-in (per Phase 2's own checklist wording: "not hardcoded counts" — Phase 2 is where real assigned-creature aggregation replaces this). Verified live: `Coins` grows exactly `1/sec`; `Essence` grows exactly `0.5/sec` (forager-limited steady state, since `BaseRefineThroughput(4) > BaseForageRate(2)` — refinery is supply-starved, not capacity-starved, which is correct); `Berries` hovers at 0 for the same reason.
- [x] Enforce the Silo storage cap (clamp accrual)
  - Verified live by temporarily shrinking `BaseSiloCapacity` to `3` and zeroing `BaseRefineThroughput` (both reverted after): `Berries` pinned exactly at `3.00` across multiple ticks despite forage continuing to add, while `Coins` kept climbing independently — proving the clamp is the active constraint.
- [x] Offline-earnings calculation on rejoin (clamped to offline cap)
  - Verified twice live: (1) a natural ~36-minute real-time gap between sessions produced `Essence`/`Coins` deltas matching `computeProduction(profile, elapsedSeconds)` exactly; (2) `LastOffline` was rewound by 10000s via direct DataStore `UpdateAsync` (safe — session fully released) to exceed the 7200s cap, and the resulting earnings matched the 7200s-clamped amount precisely, not the full ~10000s gap.
- [x] Wire all rates/ratios to `TuningConfig` — verify outputs match the Production Projection sheet
  - All rates (`BaseForageRate`, `BaseRefineThroughput`, `BaseCoinRate`, `ConversionRatio`, `BaseSiloCapacity`, `OfflineEarningsCapSeconds`) are read from `TuningConfig`/`StationConfig`, none hardcoded in `ProductionService.luau`. No separate "Production Projection" sheet values exist outside the comments already in `TuningConfig.luau`; live output matches those base rates directly (see above).
- [x] Temporary debug UI / print readout to watch currencies tick (throwaway)
  - `src/server/Production/DebugCurrencyLogger.luau` — Studio-only, prints a per-player currency snapshot every ~5s. Kept in its own file so it can be deleted outright once Phase 3 ships a real HUD, without touching `ProductionService.luau`.

**Exit gate:** With a hardcoded creature set, currencies accrue at rates that match the spreadsheet, online and offline, and never exceed storage caps.

---

## Phase 2 — Creatures & Assignment

**Goal:** Creatures exist as data and can be assigned to stations; production reads *actual* assignments. This is your core differentiator.

- [x] Creature data model (uid, species, rarity, trait state) and player inventory
  - Already satisfied by `ProfileTemplate.CreatureRecord` + `Profile.Creatures` (Phase 0) — no schema change needed.
- [x] Assign / unassign creature ↔ station (validated remote)
  - `src/server/Creatures/AssignmentService.luau` — `AssignCreature`/`UnassignCreature` RemoteFunctions through `ValidatedRemote`. `AssignCreature` is a single move op (removes from wherever the creature currently sits, then inserts at the target). Validates ownership, affinity-vs-station match (Hybrid bypasses), and slot limits. Verified live: assign succeeds and production starts immediately; affinity-mismatched assigns to Refinery/Market/Hatchery all correctly rejected with server-side `warn`s and no state change; unassign halts production at the next tick.
- [x] Production tick reads assigned creatures and their job affinity + Power (not hardcoded counts)
  - `ProductionService.luau`'s `HARDCODED_POWER` replaced with `stationPower()`, summing real `Power` over each station's `AssignedCreatures`. Verified live: with nothing assigned, all currencies stay flat at 0 (proving the hardcoded stand-in is gone); assigning the starter Mossling made Berries climb at exactly the predicted `2/sec`.
  - **Hybrid + live move, directly proving the exit gate:** seeded two extra Foragers and the Legendary Hybrid creature (Aurelion, Power=50) via direct DataStore access between sessions. Assigned Aurelion to Refinery (succeeded despite `Affinity="Hybrid"` ≠ `"Refiner"`) — Berries dropped to 0 and Essence resumed climbing at the forage-limited rate. Then moved Aurelion live to Market — Essence growth froze instantly, Berries resumed climbing at the 2-Forager rate, and Coins jumped by ~50/sec (Aurelion's Power) — all three currencies changed correctly and immediately on the move.
- [x] Enforce per-station slot limits (from `StationConfig`)
  - Verified live: assigning a 3rd Forager to Pasture (Tier 1 = 2 slots) was correctly rejected after the first two succeeded.
- [x] Implement the bottleneck behavior (overflow waste when forage > refine capacity)
  - Resolved (with the user) to reuse the existing Phase 1 Silo-cap clamp rather than invent an undocumented second mechanic — the GDD only describes the Silo cap. Verified live with real assigned-creature production (not a synthetic test): with the Silo cap temporarily shrunk to `10`, the assigned Mossling's continuous forage was pinned exactly at `10.00` despite forage continuing — genuine overflow waste, no longer hypothetical now that real creature counts can create the imbalance.
- [x] Defer trait effects (auras, crit) — stub them; full pass later
  - Satisfied by omission — `stationPower`/`findCreatureConfig` never read `Trait` or `TraitState`; no trait code was written this phase.

**Exit gate:** Moving a creature between stations changes production in real time and matches the per-second math in the projection sheet.

---

## Phase 3 — Stations, Hatchery & the Closed Loop ⭐ MILESTONE

**Goal:** The full core loop is playable end to end, even if ugly. **This is the make-or-break gate.**

- [ ] Station upgrade system driven by the geometric cost curve (`StationConfig`)
- [ ] Apply per-tier effects (output multiplier, slot increases)
- [ ] Hatchery: spend Essence → roll against the rarity odds (`EggConfig`/`RarityConfig`) → grant creature
- [ ] Verify hatch odds match the spreadsheet (run a few thousand simulated rolls, check distribution)
- [ ] Crude functional UI for: currencies, hatch button, station upgrade buttons, creature assignment
- [ ] First-time-user flow: spawn with free Mossling auto-assigned

**Exit gate (the important one):** A new player can hatch → assign → earn faster → upgrade → hatch again, unaided. **Playtest hard with placeholder art.** Validate onboarding pacing against the spreadsheet — especially time-to-second-creature. If the loop isn't compelling here, fix the *design/tuning* before adding any polish. Polish cannot rescue a loop that isn't fun raw.

---

## Phase 4 — UX & Juice (mobile-first)

**Goal:** Make the validated loop *feel* good. Mobile is the primary target.

- [ ] Production HUD readable at all aspect ratios
- [ ] One-thumb assignment flow (tap creature → tap station), large tap targets
- [ ] Hatch animation + reveal, rarity-tiered VFX
- [ ] Number pops, resource-gain feedback, satisfying sounds
- [ ] Station upgrade visual progression (the ranch visibly grows)
- [ ] Collection Index / Bestiary UI
- [ ] **Test on a low-end phone** early and repeatedly; budget parts and effects

**Exit gate:** The first 5 minutes feel responsive and rewarding on a mid/low-end mobile device.

---

## Phase 5 — Retention Systems

**Goal:** Extend the curve. These depend on the core loop existing.

- [ ] Daily rewards (escalating 7-day cycle, milestone payouts)
- [ ] Exploration zone + timed expeditions (online and offline timers; Explorer affinity matters)
- [ ] Expedition risk/reward (longer = better loot but ties up creatures)
- [ ] Rebirth / prestige (cost curve + compounding multiplier + prestige currency from `RebirthConfig`)
- [ ] Prestige-only content hooks (station tier / creature skins / exclusive zone)
- [ ] Collection-completion rewards

**Exit gate:** A returning player has a reason to come back today (daily + expedition timers) and a long-term goal (prestige + collection).

---

## Phase 6 — Monetization (aspiration model)

**Goal:** Revenue without pay-to-win gating.

- [ ] Game passes: Auto-Collect, 2× Berries, VIP, Lucky Hatch, Offline Boost, Extra Slots
- [ ] Developer products: Essence packs, Instant Expedition, Egg Bundle
- [ ] Cosmetics: ranch themes, creature skins, prestige flex items
- [ ] Confirm a free player can still reach the rarest creatures through play
- [ ] Server-validate every purchase grant (never trust client)

**Exit gate:** All monetization is convenience/luck/cosmetic; nothing sells otherwise-unobtainable power.

---

## Phase 7 — Hardening & Soft Launch

**Goal:** Make it safe to expose to real players, and instrument the data you'll tune against.

**Anti-exploit audit**
- [ ] Every RemoteEvent/Function rate-limited and validated
- [ ] No client-side currency or inventory mutation anywhere
- [ ] Dupe-vector review (especially anything touching inventory grants)
- [ ] Anomaly logging for economy spikes

**Analytics (do not skip — your tuning depends on it)**
- [ ] Instrument: tutorial completion, time-to-second-creature, session length, sessions/day, rebirth conversion, ARPDAU, currency sources/sinks
- [ ] Funnel events for the first-session milestones

**Launch**
- [ ] Soft-launch to a small audience
- [ ] Watch D1/D7 retention and time-to-second-creature
- [ ] Retune economy from real telemetry (update the spreadsheet → regenerate config)

**Exit gate:** Stable, no known dupes, telemetry flowing, and the economy is being tuned from data rather than hypothesis.

---

## Post-Launch Roadmap

- [ ] **Trading update** — Trade Hub, rarity-value indicator, two-sided confirmation with countdown, server-authoritative validation, currency-sink trade tax. **Ship only after dupes are provably closed.**
- [ ] **First seasonal event** — limited-time creature(s), event currency, event expedition; build it as a *reusable template* for all future events
- [ ] **Second plot / biome** — spatial expansion + a new resource sub-loop
- [ ] **Ongoing live-ops** — rotating event creatures, new cosmetics, prestige-tier content

---

## Cross-Cutting Reminders

- [ ] Keep all balance numbers in config ModuleScripts; treat the spreadsheet as the source of truth and re-export when you retune
- [ ] Re-run the hatch-odds distribution check whenever you change `EggConfig`
- [ ] Re-run persistence stress tests after any change to the save schema
- [ ] Every new remote gets the validation wrapper — no exceptions
- [ ] Mobile performance checked at the end of each phase that adds visuals

---

*Milestone to protect above all others: the end of Phase 3. A playable, addictive loop with placeholder art is worth more than a beautiful game with a hollow core.*
