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
- [ ] Integrate a session-locked datastore wrapper (ProfileService or equivalent)
- [ ] Define the player profile schema (currencies, creatures, stations, rebirths, dailyStreak, expeditions, unlockedZones, lastOffline)
- [ ] Implement load on join / save on leave / autosave interval
- [ ] **Stress test:** disconnect mid-session, join from two clients, force-quit during a write, BindToClose on shutdown
- [ ] Confirm no data loss and no duplication across all stress cases

**Server framework**
- [ ] Single authoritative player-state container on the server
- [ ] RemoteEvent/Function layer with a *mandatory validation wrapper* (ownership check, type check, rate limit) — build this before any gameplay remote
- [ ] Server tick loop (drives production; interval from `TuningConfig`)

**Exit gate:** A player can join, get a persisted profile, reconnect without losing or duplicating data, and the server tick is running. Nothing is playable yet — that's correct.

---

## Phase 1 — Economy Core (headless)

**Goal:** The three-currency production chain flows correctly server-side, matching the spreadsheet. Still no real UI.

- [ ] Implement Berries / Essence / Coins as authoritative server state
- [ ] Production tick: foragers → Berries, Refinery converts Berries → Essence (respect conversion ratio), Market → Coins
- [ ] Enforce the Silo storage cap (clamp accrual)
- [ ] Offline-earnings calculation on rejoin (clamped to offline cap)
- [ ] Wire all rates/ratios to `TuningConfig` — verify outputs match the Production Projection sheet
- [ ] Temporary debug UI / print readout to watch currencies tick (throwaway)

**Exit gate:** With a hardcoded creature set, currencies accrue at rates that match the spreadsheet, online and offline, and never exceed storage caps.

---

## Phase 2 — Creatures & Assignment

**Goal:** Creatures exist as data and can be assigned to stations; production reads *actual* assignments. This is your core differentiator.

- [ ] Creature data model (uid, species, rarity, trait state) and player inventory
- [ ] Assign / unassign creature ↔ station (validated remote)
- [ ] Production tick reads assigned creatures and their job affinity + Power (not hardcoded counts)
- [ ] Enforce per-station slot limits (from `StationConfig`)
- [ ] Implement the bottleneck behavior (overflow waste when forage > refine capacity) — this is the intended tension
- [ ] Defer trait effects (auras, crit) — stub them; full pass later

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
