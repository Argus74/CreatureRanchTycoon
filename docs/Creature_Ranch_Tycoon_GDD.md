# Creature Ranch Tycoon — Game Design Document

**Version:** 0.1 (MVP scope)
**Platform:** Roblox (mobile-first, cross-platform)
**Genre:** Collection Tycoon / Management Sim
**Target audience:** 9–16 core, with 18–34 "cozy optimizer" secondary
**One-line pitch:** Hatch creatures, assign them to jobs around your ranch, and optimize a production chain to unlock rarer creatures — a tycoon where your collection *works* instead of just sitting in your inventory.

---

## 1. Design Pillars

These three pillars resolve every scope and feature decision. If a feature doesn't serve one, cut it.

1. **The collection does the work.** Unlike passive pet sims where pets are just walking multipliers, creatures here are *assigned to jobs* and have affinities. Owning a creature is step one; placing it correctly is the gameplay. This is the core differentiator.
2. **A visible, buildable ranch.** Progression is spatial and legible. Players watch their plot fill with stations and creatures. Tycoon spatial growth, not a static menu hub.
3. **Aspiration over gating.** Monetization sells convenience, cosmetics, and luck — never hard walls. Per the 2026 meta, players spend on status and rarity, not time-skips.

---

## 2. Differentiation From Existing Pet Sims

Be explicit about why this isn't "Pet Simulator with a barn."

| Typical pet sim | Creature Ranch Tycoon |
|---|---|
| Pets are passive stat multipliers | Creatures have **job affinities**; placement is a puzzle |
| Walk around, open eggs | A **production chain** (forage → refine → sell) gates progress |
| Static hub world | A **buildable ranch plot** that visibly grows |
| Power comes from owning the rarest pet | Power comes from owning *and correctly deploying* a balanced team |
| Content = more eggs | Content = expeditions, station tiers, prestige creatures, events |

The optimization layer (which creature on which station, given affinities and traits) is the depth that retains the secondary "cozy optimizer" audience and gives content creators something to theory-craft.

---

## 3. Core Loop

### 3.1 The 5-minute hook (the thing that must be perfect)

> hatch creature → assign it to a job → earn faster → upgrade a station → unlock the next creature → repeat

Every step must deliver a visible, audible micro-reward (number pop, particle, sound). The loop should turn over **twice within the first 5 minutes** so the player feels the rhythm before deciding to stay.

### 3.2 The production chain

The three resources are a *chain*, not three parallel meters. This is what makes it a tycoon rather than an idle clicker.

```
Foragers (Pasture) ──► BERRIES ──► Refinery ──► ESSENCE ──► Hatchery / Upgrades
                                                    │
Merchants (Market) ◄── goods ◄── creatures          └──► unlock better creatures
        │
        └──► COINS ──► plots, cosmetics, convenience
```

- **Berries** — raw resource. Forager creatures produce them at the Pasture.
- **Essence** — refined currency. The Refinery converts Berries → Essence. Used to hatch eggs and upgrade stations. The primary progression currency.
- **Coins** — soft currency. Earned when Merchant creatures sell goods at the Market. Spent on plot expansion, decor, and convenience.

The chain creates natural bottlenecks the player resolves by upgrading stations and rebalancing their creature assignments — that's the moment-to-moment gameplay.

---

## 4. MVP Scope (Launch Content)

Locked to your spec. Resist scope creep here; depth comes from tuning, not more systems.

- **1 ranch plot** (expandable later, but one at launch)
- **12 creatures** (within your 10–15 target — roster in §5)
- **3 resource types** (Berries, Essence, Coins — §3.2)
- **5 upgrade stations** (§6)
- **1 exploration zone** (§7)
- **Creature fusion / Star Levels** (§8 — the duplicate-creature sink)
- **Daily rewards** (§9)
- **Rebirth / prestige** (§10)
- **Trading: NOT at launch** (designed in §11, shipped post-launch)

---

## 5. Creature Roster (MVP — 12 creatures)

Each creature has a **rarity**, a **job affinity** (which station it's best at), a **base output**, and a **trait** (the spice that creates team-building decisions). Rarity gates hatch odds and trade value later.

| # | Creature | Rarity | Affinity | Base Output | Trait |
|---|----------|--------|----------|-------------|-------|
| 1 | Mossling | Common | Forager | Low | *Starter* — given free; tutorial creature |
| 2 | Pebblepup | Common | Refiner | Low | — |
| 3 | Tradefinch | Common | Merchant | Low | — |
| 4 | Burrowmole | Uncommon | Explorer | — | Cuts expedition time 10% |
| 5 | Sunhare | Uncommon | Forager | Med | **Aura:** +5% output to adjacent creatures |
| 6 | Emberkit | Uncommon | Refiner | Med | Refines in bursts (spiky but high) |
| 7 | Glimmerfox | Rare | Merchant | Med-High | **Crit sale:** 8% chance for 3× coin payout |
| 8 | Thornbeast | Rare | Forager | High | High yield but slower cycle (throughput puzzle) |
| 9 | Crystalith | Rare | Refiner | High | Reduces Essence conversion cost |
| 10 | Stormwyrm | Epic | Explorer | — | Boosts rare-find chance on expeditions |
| 11 | Grovelord | Epic | Forager | Very High | **Field buff:** +10% to all Pasture foragers |
| 12 | Aurelion | Legendary | Hybrid (all) | Very High | Provides a small bonus to *every* job; prestige flex piece |

**Design notes:**
- The Common trio (1–3) seeds one creature per economy node so a new player immediately understands the chain.
- Aura/field-buff traits (Sunhare, Grovelord) create **placement adjacency puzzles** — where you put a creature matters, not just which station.
- Aurelion is the aspirational chase. It should be rare enough to be a status symbol but obtainable through play, not paywalled.
- A **Collection Index / Bestiary** UI tracks owned creatures and grants completion rewards — the "gotta catch 'em all" retention driver.

---

## 6. Stations (5 for MVP)

| Station | Function | Upgrade effect |
|---------|----------|----------------|
| **Hatchery** | Spend Essence to hatch eggs into creatures; houses **Fusion** (§8) | Faster hatch, better odds, more simultaneous eggs |
| **Pasture** | Where Forager creatures are assigned; produces Berries | More Forager slots, higher base Berry rate |
| **Refinery** | Converts Berries → Essence; houses Refiner creatures | Better conversion ratio, more Refiner slots |
| **Market** | Merchant creatures sell goods → Coins | Higher Coin payout, more Merchant slots |
| **Silo (Storage)** | Caps how many resources you can bank | Raises storage cap (gates idle/offline overflow) |

The Silo is deliberately a "boring" but essential upgrade — it forces the player to keep investing and creates the offline-earnings cap that's later monetizable (§12).

---

## 7. Exploration Zone (MVP — 1 zone)

A separate area where the player sends creatures on **timed expeditions** to find eggs, rare resources, and occasionally new creatures not available from the standard Hatchery.

- **Why it matters:** Expeditions are the primary *return trigger*. "Come back in 8 minutes for your reward" drives session frequency far better than pure idle accrual.
- **Loop:** select an expedition → assign 1–3 creatures (Explorer affinity = faster/better loot) → timer runs (online or offline) → collect rewards.
- **Risk/reward dial:** longer expeditions = better loot but tie up creatures, removing them from production. This is a real strategic tradeoff, not a flat timer.
- Expedition tiers unlock with rebirths/progression to extend the content curve cheaply.

---

## 8. Creature Fusion (Star Levels)

The sink for duplicate creatures — the answer to "what do I do with my ninth Pebblepup." The Hatchery and expeditions mint creatures indefinitely while station slots stay finite, so without a sink duplicates are dead pulls and the Hatchery loses its excitement. Fusion turns every duplicate into progress.

**Core mechanic:**
- Every creature has a **Star Level**, ★1–★5. Creatures hatch at ★1.
- At the **Hatchery** (fusion is a Hatchery function — no sixth station), the player selects a kept creature and consumes duplicates *of the same species* to advance it one star. Consumed copies are **destroyed**.
- Baseline copy costs (initial tuning values): ★2 = 1 copy, ★3 = 2, ★4 = 3, ★5 = 5 — 11 copies total to max a species.
- Each fusion also costs a small **Essence fee** scaling with rarity (a second currency sink for economy health, §17).
- All values (copies-per-star, per-star multiplier, Essence fees) live in a **FusionConfig** — data-driven like everything else (§14).

**What stars do:**
- Each star adds **+25% to base output** (★5 = 2× output).
- **Explorers** (no base output) instead gain expedition Power per star, so every species benefits.
- Stars multiply **both base output and trait percentages** (e.g. a ★3 Sunhare's +5% aura becomes +7.5%), so fusing a trait creature deepens the adjacency puzzle, not just raw throughput.
- Design intent: a ★4 Common legitimately rivals a ★1 Rare. Rarity gates the *ceiling*; stars reward *investment*. This adds a new axis to the placement puzzle (pillar 1) and gives Commons lasting value.

**Rules & guardrails:**
- Only **idle** creatures can be consumed (not assigned to a station, not on an expedition) — no auto-unassignment. The fusion *target* may remain assigned; its output improves in place.
- Server validates: species match, ownership of all creatures, idle status of consumed copies, Essence balance.
- Stars reset on rebirth like all creature progress (§10).
- If/when trading ships (§11), star level travels with the creature — starred creatures become the natural high-value trade goods. Fusion's copy-destruction also relieves duplicate pressure on the pre-trading economy, directly serving §11's dupe-risk concerns.

**Player-facing loop:**
- A duplicate hatch is never a dead pull — creature cards show star pips and fusion progress ("2/3 to next ★"), so every dupe reads as visible progress.
- The first duplicate hatched triggers a one-line tutorial tooltip introducing fusion.

---

## 9. Daily Rewards

Standard escalating 7-day cycle, looping with a richer payout every 7th day. Rewards should include Essence, a guaranteed egg, and on milestone days a chance at a Rare creature or exclusive cosmetic. Keep it simple — this is a retention checkbox, not a feature to over-design.

---

## 10. Rebirth / Prestige

Reset ranch progress (creatures, stations, resources) in exchange for a permanent **Prestige multiplier** and access to **prestige-only content** (a prestige station tier, prestige creature skins, an exclusive expedition zone).

- First rebirth should be reachable in roughly the first play session or two — early prestige teaches the system and hooks the long-term loop.
- Each subsequent rebirth costs more and gives diminishing-but-permanent gains (classic tycoon curve).
- Prestige currency could later feed a separate cosmetic/creature shop — design the hook now, expand post-launch.

---

## 11. Trading (Post-Launch — Designed, Not Shipped)

Trading is the long-term retention and player-to-player value engine (the single strongest pattern on Roblox in 2026). Ship it as the first major update, not at launch — it needs a stable economy and anti-exploit foundation first.

**Design requirements when it ships:**
- Creature-for-creature and creature-for-currency trades via a **Trade Hub** zone.
- A clear **rarity-based value indicator** to reduce scams (without hard-blocking trades). Star Level (§8) travels with the creature and factors into the value indicator — starred creatures are the premium trade goods.
- A **mandatory two-sided confirmation** screen with a countdown to prevent last-second swap scams.
- Server-authoritative trade validation; never trust the client on item ownership.
- Consider a small Coin trade tax as a currency sink (economy health).
- **Do not** introduce trading until duplication exploits are ruled out — a dupe bug post-trading can destroy the economy permanently.

---

## 12. Monetization (Aspiration Model)

Sell convenience, luck, and cosmetics. Avoid hard pay-to-win gates.

**Game Passes (one-time):**
- Auto-Collect (auto-gathers produced resources)
- 2× Berries (or a "VIP" bundle with multiple small perks + cosmetic tag)
- Extra creature/station slots
- Lucky Hatch (improved Hatchery odds)
- Offline Earnings boost (raises the offline accrual cap set by the Silo)

**Developer Products (consumable):**
- Essence packs
- Instant-finish expedition / instant-hatch
- Egg bundles

**Cosmetics (the aspiration layer — your healthiest long-term revenue):**
- Ranch decor and themes
- Creature skins / shiny variants
- Prestige flex cosmetics and nameplate effects

**Principle:** A free player should always be able to reach the rarest creatures through play. Paying buys *speed, style, and luck*, never exclusive power that's otherwise unobtainable. This protects the trading economy's integrity and the game's reputation.

---

## 13. Onboarding Pacing Targets (First Session Tuning)

Concrete targets to make the first 5 minutes addictive. Treat these as initial tuning values to playtest and adjust — the *shape* of the curve matters more than exact numbers.

| Time | Milestone |
|------|-----------|
| 0:00 | Spawn with ranch + free Mossling (Forager) auto-assigned to Pasture |
| 0:10 | First Berries visibly accrue; first number-pop reward |
| 0:30 | Enough Berries to run the Refinery for the first time → first Essence |
| 1:00 | First Hatchery use → hatch creature #2 (a Refiner); player learns assignment |
| 1:30 | Second creature placed; production visibly speeds up (loop turns once) |
| 3:00 | First station upgrade affordable → tangible jump in output |
| 4:00 | First expedition unlocked → return-trigger established |
| 5:00 | Third creature unlocked; player understands the full loop and the path forward |

The single most important metric here is **time-to-second-creature** — it should land near the 60–90s mark. If new players churn, this is the first number to inspect.

---

## 14. Technical Architecture (Roblox)

Notes for implementation, oriented to a returning developer.

**Data & persistence:**
- Use a **session-locked datastore wrapper** (ProfileService or equivalent) — non-negotiable for an economy game. Prevents item loss and is the first line of defense against duplication.
- Player profile schema (sketch):
  ```
  Profile = {
    Currencies = { Berries, Essence, Coins },
    Creatures  = { [uid] = { species, rarity, starLevel, traitState } },
    Stations   = { [stationId] = { tier, assignedCreatures = {} } },
    Rebirths   = number,
    PrestigeMult = number,
    DailyStreak = { lastClaim, day },
    Expeditions = { active = {...} },
    UnlockedZones = {},
    LastOffline = timestamp
  }
  ```

**Server authority (critical):**
- All currency, production, and hatch logic runs **server-side**. The client only sends *intents* (e.g., "assign creature X to station Y") via RemoteEvents/Functions.
- Validate every remote call: does the player own the creature? Is the station theirs? Is the action rate-limited? Never trust client-reported amounts.

**Production model:**
- Compute production on a **server tick** (e.g., every 1–3s) for online players, with values clamped to the Silo cap.
- **Offline earnings:** on rejoin, calculate `(now − LastOffline)` against the player's production rate, clamped to the offline cap. This is both a core AFK-appeal feature and a monetization lever (gamepass raises the cap).

**Anti-exploit checklist:**
- Server-authoritative everything (above).
- Rate-limit and sanity-check all RemoteEvents.
- No client-side currency mutation.
- Defer trading until dupe vectors are closed.
- Log anomalous economy spikes for review.

**Mobile-first UI:**
- Large tap targets; one-thumb creature assignment (tap creature → tap station).
- Readable resource HUD at all aspect ratios.
- Test on a low-end phone early and often — most of your audience is on mobile.

---

## 15. Live-Ops & Content Roadmap

The game is designed for cheap, repeatable updates — lean into that.

- **Launch (MVP):** §4 scope. Goal: validate the core loop and retention.
- **Update 1 — Trading:** Trade Hub + anti-scam confirmation (§11). The big retention unlock.
- **Update 2 — First Seasonal Event:** limited-time event creature(s) + event currency + event expedition. Repeatable template for all future events.
- **Update 3 — Second Plot / Biome:** spatial expansion + a new resource sub-loop.
- **Ongoing:** rotating event creatures, new cosmetics, prestige-tier content. Event creatures drive both engagement spikes and trade-economy churn.

Because the underlying systems (creatures, stations, expeditions, eggs) are data-driven, most new content = new config entries + art, not new code. Build the systems so a designer can add a creature or expedition without an engineer.

---

## 16. Success Metrics (KPIs)

- **D1 / D7 retention** — the primary health signals.
- **Tutorial completion rate** — should be >80%; if not, fix onboarding pacing (§13).
- **Time-to-second-creature** — the leading churn predictor.
- **Average session length** and **sessions/day** — expeditions should lift sessions/day.
- **ARPDAU** — watch the cosmetic vs. consumable split; healthy games skew cosmetic over time.
- **Rebirth conversion** — % of players who reach first prestige (long-term retention proxy).

---

## 17. Risks & Mitigations

| Risk | Mitigation |
|------|-----------|
| Duplication exploit destroys economy | Session-locked saves, server authority, delay trading until audited |
| Reads as "just another pet sim" | Lead all marketing with the *assignment/optimization* hook; make adjacency traits visible early |
| Onboarding too slow → churn | Hit the §13 pacing targets; obsess over time-to-second-creature |
| Mobile performance | Test low-end devices early; budget part counts and effects |
| Trend chases the theme | The systems are theme-agnostic; reskin events without rebuilding the loop |
| Economy inflation over time | Build currency sinks (cosmetics, trade tax, prestige costs) from the start |

---

## 18. Open Questions (To Resolve Before Build)

- Exact rarity hatch-odds table and Essence costs per egg tier.
- Fusion tuning (§8): copies-per-star curve, per-star output/trait multiplier, and Essence fees per rarity.
- Number of station tiers at launch (recommend 5–8 per station for a satisfying early curve).
- Offline earnings cap baseline (and the gamepass-boosted cap).
- Visual/art direction for creatures — cohesive "nature spirit" theme vs. broader variety.
- Expedition reward tables and timer lengths per tier.

---

*This document covers the MVP. Trading, events, and additional biomes are designed at the system level but intentionally deferred to keep the launch focused and shippable.*
