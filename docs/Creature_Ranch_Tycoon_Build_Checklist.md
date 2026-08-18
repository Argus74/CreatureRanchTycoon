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

- [x] Station upgrade system driven by the geometric cost curve (`StationConfig`)
  - `src/server/Stations/StationUpgradeService.luau` — `UpgradeStation` RemoteFunction through `ValidatedRemote`; costs Essence per `StationConfig[name].Tiers[nextTier].UpgradeCost`, rejects past Tier 8. Verified live via a real simulated mouse click on the rendered Silo upgrade button: Essence dropped by exactly `56` and Silo's Tier went 1→2.
- [x] Apply per-tier effects (output multiplier, slot increases)
  - No new math needed — `ProductionService`/`AssignmentService` already read `profile.Stations[name].Tier` live (Phase 1/2), so mutating `Tier` was sufficient. Verified live: after upgrading Pasture to Tier 2, an isolated forage-rate measurement read exactly `2.300/sec` (`Power(1) × BaseForageRate(2) × OutputMult(1.15)`). After upgrading to Tier 3, a 3rd Forager assignment — previously rejected at 2 slots — succeeded immediately (3 slots at Tier 3).
- [x] Hatchery: spend Essence → roll against the rarity odds (`EggConfig`/`RarityConfig`) → grant creature
  - `src/server/Creatures/HatcheryService.luau` — `HatchEgg` RemoteFunction; weighted cumulative-bucket roll over `EggConfig[eggName].Odds`, then uniform pick among `CreatureConfig` entries of the rolled rarity. Verified live: hatching deducted the correct Essence per egg tier and granted real, correctly-typed creatures (confirmed via `GetPlayerState`); a 6th rapid hatch call was correctly rate-limited (`MaxCalls=5/sec`).
- [x] Verify hatch odds match the spreadsheet (run a few thousand simulated rolls, check distribution)
  - Re-ran the identical roll algorithm standalone against the real `EggConfig` (8,000 rolls × 3 egg tiers). All observed frequencies matched configured `Odds` within ~1 percentage point across all 5 rarities for `BasicEgg`/`RareEgg`/`EpicEgg`.
- [x] Crude functional UI for: currencies, hatch button, station upgrade buttons, creature assignment
  - `src/client/Hud.luau` — vanilla `Instance.new()` GUI (no Rojo/StarterGui path exists; no UI library installed), polling `GetPlayerState` every 1s. Verified live both by `screen_capture` (renders currency bar, hatch/upgrade/assign buttons with correct live values) and by an actual simulated mouse click on a rendered button driving a real `UpgradeStation` call end-to-end — not just direct remote invocation.
- [x] First-time-user flow: spawn with free Mossling auto-assigned
  - `PlayerDataService.grantStarterCreatureIfNew` now also inserts the new uid into `Stations.Pasture.AssignedCreatures` directly (trusted server-internal grant, bypasses the validated-remote path intentionally). Verified live on a wiped/fresh profile: the Mossling was already present in `Pasture.AssignedCreatures` on the very first `GetPlayerState` call after join, with production already flowing — zero client action required.
  - **Soft-lock fix (verified live 2026-06-29):** playtesting surfaced that a fresh profile had no path to Essence — `grantStarterCreatureIfNew` added a Forager (Pasture) but nothing could convert Berries without a Refiner, and hatching (the only way to get one) costs Essence. Fix: `grantStarterCreatureIfNew` also sets `Currencies.Essence = EggConfig.BasicEgg.CostEssence` (derived from config, not hardcoded). `HatcheryService` gained a `HasHatchedBefore` flag (added to `ProfileTemplate` schema; `Reconcile()` backfills existing saves as `false`) and `pickGuaranteedStarterRefiner()` — the very first hatch ever, regardless of egg type, yields the Common Refiner filtered by affinity (currently Pebblepup, SpeciesId=2), not a random roll. Re-verified live on a DataStore-wiped profile: (1) Essence=20 on fresh join, exactly matching `EggConfig.BasicEgg.CostEssence`; (2) first hatch → Pebblepup every time; (3) Pebblepup assigned to Refinery → Essence accrued immediately; (4) three subsequent hatches (Tradefinch Common, Emberkit Uncommon, Burrowmole Uncommon) — all random, confirming the guarantee fired exactly once.

**Exit gate (the important one):** A new player can hatch → assign → earn faster → upgrade → hatch again, unaided. **Playtest hard with placeholder art.** Validate onboarding pacing against the spreadsheet — especially time-to-second-creature. If the loop isn't compelling here, fix the *design/tuning* before adding any polish. Polish cannot rescue a loop that isn't fun raw.

---

## Phase 4 — UX & Juice (mobile-first)

**Goal:** Make the validated loop *feel* good. Mobile is the primary target.

- [x] Production HUD readable at all aspect ratios
  - **Verified live (2026-06-29).** `src/client/Hud.luau`: scale-width currency bar pinned to top (`UDim2.new(1,0,0,56)`), bottom tab bar (`Ranch`/`Creatures`/`Hatch`/`Bestiary`, `UDim2.new(1,0,0,64)`), content frame fills the remainder. Currency values, station cards, tier-progress bars, and upgrade buttons all rendered correctly at tested aspect ratios. User confirmed the menu looked good on mobile devices and clicking worked correctly.
- [x] One-thumb assignment flow (tap creature → tap station), large tap targets
  - **Verified live (2026-06-29).** `src/client/HudComponents/CreaturesPanel.luau`: tap a creature card (72px tall) → bottom sheet slides up with one 56px button per affinity-matching station + Unassign/Cancel → tap to commit. Two bugs caught and fixed during live testing: (1) all three station buttons were showing for every creature regardless of affinity — fixed with a `STATION_AFFINITY` filter applied in `openSheet()`; (2) tapping buttons only closed the sheet without assigning — root cause was `ZIndexBehavior.Global`: scrim at ZIndex=40 beat sheet buttons at default ZIndex=1 in the input hit-test; fixed with `button.ZIndex = 51`. User confirmed assignment works correctly.
- [x] Hatch animation + reveal, rarity-tiered VFX
  - **Verified live (2026-06-29).** `src/client/HudComponents/HatchReveal.luau`: full-screen scrim + card pop-in (Back easing), egg→"Hatched!" swap at 0.8s, rarity-tinted card color via `RarityColors`, tap-or-3s-timeout dismiss. User confirmed the hatch reveal animation worked.
- [x] Number pops, resource-gain feedback, satisfying sounds
  - **Verified live (2026-07-03).** `src/client/HudComponents/NumberPop.luau` spawns a rising/fading "+N" label per currency tick. Three UI sounds wired via `src/client/SoundPlayer.luau` (fire-and-forget transient `Sound` in `SoundService`) and `src/shared/Config/SoundConfig.luau` (swap IDs here to change sounds globally): hatch chime plays at the start of `HatchReveal.show()`; upgrade sound plays only when `UpgradeStation` returns `true`; currency-gain clink plays at most once every 3 seconds when any currency increases. User confirmed all sounds work correctly.
- [x] Station upgrade visual progression (the ranch visibly grows)
  - **Verified live (2026-07-03).** Two layers: (1) 2D — `RanchPanel.luau` tier-progress bars (from earlier); (2) 3D — a full per-player physical ranch. `ServerStorage.RanchPlotTemplate` (MCP-built, lives in the .rbxl, ~110 instances) holds the five station models whose decorative parts carry a `MinTier` attribute (1–8); `Workspace.Plots` holds 6 plot anchors facing the central spawn strip. `src/server/Plots/PlotService.luau` claims a free anchor per player on join, clones the template, stamps the owner's name on the gate sign, and teleports them to their gate. `src/server/Plots/StationVisualsService.luau` shows/hides tagged parts by comparing `MinTier` to the profile's station tiers (data-driven: a new tier visual is a Studio part + attribute, no code change); `StationUpgradeService` refreshes the station's visuals on every successful upgrade. Verified live: visible-part counts matched profile tiers exactly across all 5 stations on join; upgrading Hatchery T2→T3 revealed exactly the 3 heat-lamp parts and Silo T3→T4 added its 4th ring, both in real time through the real validated remote. Side fix this required: the HUD's opaque content frame covered the entire screen, so the ranch was never visible in play — tapping the active tab now closes the panel to show the world (reopen verified). Also fixed en route: tab buttons got names + explicit `LayoutOrder`/`SortOrder` after the runtime list layout was observed sorting by Name, which had scrambled the tab order.
- [x] Collection Index / Bestiary UI
  - **Verified live (2026-07-03), user signed off.** `src/client/HudComponents/BestiaryPanel.luau`: 3-column grid over the full `CreatureConfig` roster (12 entries), owned creatures shown with name/rarity color/affinity, undiscovered ones shown as a locked "???" placeholder, computed live from `GetPlayerState().Creatures`.

**Exit gate: REACHED (2026-07-03).** All Phase 4 items verified live; user playtested the 3D ranch plot and stations and signed off on the look. (Low-end physical-device testing moved to Phase 7.)

---

## Phase 5.1 — Expeditions & Creature Presence

**Goal:** Expeditions extend the curve, and creatures become visible inhabitants of the ranch instead of menu entries.

- [x] Exploration zone + timed expeditions (online and offline timers; Explorer affinity matters)
  - **Verified live (2026-07-04).** `src/shared/Config/ExpeditionConfig.luau` — 3 data-driven tiers (Meadow Scout 8 min / Deepwood Trek 20 min / Spirit Voyage 60 min; the 8-minute short tier matches the GDD's return-trigger). `src/server/Expeditions/ExpeditionService.luau` — `StartExpedition`/`ClaimExpedition` validated remotes; one active run per expedition type (`Profile.Expeditions.Active` keyed by ExpeditionId). Explorer/Hybrid Power speeds runs via `TuningConfig.BaseExploreSpeedBonus`, baked into `EndTime` at start so offline completion is a pure wall-clock check — verified: Aurelion (Hybrid P50, bonus 1.0) halved an 8-min run to exactly 240s, and an active run persisted across a full session restart with its countdown continuing. New 5th "Explore" tab (`ExplorePanel.luau`): idle cards open a multi-select bottom-sheet creature picker (1–3, shows projected duration); active cards show live countdowns and a Claim button. Refactor along the way: hatch roll/grant primitives extracted to `CreatureRollHelpers` (shared by expedition creature rewards), station-removal + expedition-lock checks to `CreatureLocks`, model resolution to `CreatureModelResolver` — hatch/assign/display all regression-verified after.
- [x] Expedition risk/reward (longer = better loot but ties up creatures)
  - **Verified live (2026-07-04).** Risk = opportunity cost per the GDD (no failure roll): starting a run pulls each creature off its station (production drops immediately — verified Thornbeast leaving Pasture) and `AssignmentService` rejects assigning on-expedition creatures (verified, plus early-claim, duplicate-run, reuse-across-runs, and duped-uid rejections all return nil). Longer tiers escalate Essence/Coins and creature-find chance (5%→35%, odds skewing Rare+ with 1% Legendary on the 60-min tier); claim rewards verified exact against config (+150/+800 on DeepTrek) and a forced `CreatureChance=1` claim granted a creature (roster 10→11). Berry rewards clamp to `ProductionService.SiloCapacity` so expeditions can't bypass the Silo.
- [x] Central exploration zone: themed, event-swappable center model displaying all online players' expedition creatures
  - **Verified live (2026-07-04).** `src/server/Expeditions/ExpeditionZoneService.luau` clones `ServerStorage.ExplorationZoneThemes[ActiveTheme]` (per `ExplorationZoneConfig` — shipping an event theme = drop in a model + one config edit) onto `Workspace.ExplorationZoneAnchor` at the map center between all six plots; SpawnLocation relocated to the shrine's edge. Expedition creatures from every online player stand in one evenly-spaced circle around the theme's `CreatureDisplayMarker`, owner-nametagged, rebuilt on start/claim/join/leave — verified appearing on start (correct radius/height), vanishing on claim. MVP theme `VerdantShrine` (MCP-built, in the .rbxl): stone disc, mossy inlay, floating spirit crystal, rune-carved standing stones, glowing trees, portal arch. Degradation drilled: a missing theme logs one warn, the zone is skipped, and expeditions still run (the zone is display-only). Not yet exercised: a true 2-player server seeing each other's shrine creatures (needs Studio's multi-client test mode).
- [x] Create a system that lets a game designer hook a creature up to a 3D model that represents it (config-driven, no engineer needed per creature)
  - **Verified live (2026-07-03).** Designer contract: drop a `Model` into `ReplicatedStorage.CreatureModels` (outside the Rojo tree, like `Remotes`) named after the creature's `Name` — or set the new optional `CreatureEntry.ModelName` override in `CreatureConfig` to share one model between species. `DefaultCreature` (a deliberately plain gray blob) is the fallback; verified live that hiding a model swaps in the fallback and restoring it swaps back, with a server warn each way. `RarityConfig` gained `DisplayScale` (Common 1.0 → Legendary 1.7) so rarity reads at a glance in 3D.
- [x] Create placeholder 3D models for the creatures and hook them up to the above system
  - **Done (2026-07-03).** All 12 creatures generated as AI meshes (MCP `generate_mesh`, ≤2500 tris each, ~3-stud bodies, consistent "stylized low-poly" prompt suffix) and stored in `ReplicatedStorage.CreatureModels` with PrimaryParts set. Only hiccup: Thornbeast's original prompt failed moderation ("thorny beast") and was reworded. Models live in the .rbxl, not git — the place file must be saved.
- [x] Add a system that lets players actually see the creatures assigned to each station, using the above 3D models
  - **Verified live (2026-07-03).** `src/server/Plots/CreatureDisplayService.luau` — stateless renderer (same shape as `StationVisualsService`): clones models into `plot.CreatureDisplays.<Station>` folders (outside the station model subtrees so the MinTier scan never touches them), arranged in a centered 6-stud row on an invisible `CreatureStand` part added to Pasture/Refinery/Market in the template, scaled by rarity, anchored/non-collide, tagged `CreatureDisplay` with `Uid`/`SpeciesId` attributes for future client polish. Refreshed from `PlotService` at plot spawn and from both `AssignmentService` handlers (refresh-all-three, since an assign can be a cross-station move). Verified live through the real remotes: creatures present at all 3 stations on join with feet flush to ground; Pasture→Refinery move in one call left no ghost; unassign despawned; rarity scaling visible (Legendary Aurelion clearly larger). Hatchery/Silo intentionally have no stands (not assignable).

**Exit gate:** Expeditions run on real timers with meaningful risk/reward choices, and a player standing on their ranch can see which creatures are working which stations. All items verified live as of 2026-07-04; awaiting a user playtest of the full expedition loop (send from the Explore tab → watch the shrine → claim) to formally close the phase.

---

## Phase 5.2 — Retention Systems

**Goal:** Give returning players a reason to come back today and a long-term goal. These depend on the core loop existing.

- [ ] Daily rewards (escalating 7-day cycle, milestone payouts)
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

**Performance**
- [ ] **Test on a low-end phone** (physical device); budget parts and effects — moved here from Phase 4 (2026-07-03), since it needs real hardware rather than the Studio emulator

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
