# Starship TrooperZ: Design Blueprint

This describes how the game works **now**, as built on `polish-phase1`. All numbers come from `lib/core/engine.dart` and `lib/core/model.dart`. If this document and the code disagree, the code is right: fix this file.

## 1. Pitch

You command the *ACV Meridian*, an Accord vessel carrying a sealed alien core to High Director Vale. Over five chapters you cross a fogged sector map. Along the way you learn what the core is saying, why the Accord wants it silenced, and what your crew will put up with. The game ends in one of 3 story endings, shaped by your decisions and your crew's trust. It can also end in one of 3 failure endings, shaped by how you managed the ship.

**Design pillars:**

1. Every choice is remembered.
2. The crew are people, not stat sticks.
3. Scarcity forces trade-offs.
4. Nothing on screen is decorative.

## 2. Architecture

```
lib/
  core/      Pure Dart: no Flutter imports. Model, rules (Cond/Eff/Check), GameEngine.
  content/   Pure data: galaxy, scenes, missions, crew, items, epilogues.
  services/  SaveService (shared_preferences), AudioService (audioplayers).
  app/       GameController: the single bridge between UI and engine. Autosaves.
  ui/        Design tokens (theme.dart), reusable widgets, panels, star map, scene views.
  screens/   Title → Setup → Intro → Bridge → Ending.
```

- **Content is data.** Scenes, missions and arrivals are built from sealed `Cond` classes (conditions such as `HasFlag`, `ChapterIn`, `TrustAtLeast`…) and `Eff` classes (effects such as `Res`, `SetFlag`, `CrewEff`, `DamageSystem`, `Heal`…). The engine interprets them. You can add a scene without touching the engine.
- **Determinism.** A seeded LCG lives inside `GameState`, so a save reproduces identical rolls. This makes the simulation test and bug reports reproducible.
- **Results, not side effects.** Engine actions return `ActionResult`, `Resolution` or `TravelReport`, each with typed `Notice`s. The UI only renders these.

## 3. Core loop

```
Plan route (fog, costs, blocked lanes)
  → Jump: upkeep is paid, duties tick, morale drifts, transit event on first traversal
  → Arrive: the story scene or encounter for this system
  → Decide: approach + optional skill check (odds shown up front)
  → Consequences: resources, flags, crew reactions, journal, missions advance
  → Station actions: scan · talk · trade · repair · upgrade · use item · accept side missions
  → repeat
```

**Upkeep per jump:**

| Resource | Cost |
|----------|------|
| Fuel | 6 − drive-core level − 1 (healthy helm officer) + 2 (damaged engines). Minimum 2. |
| Life support | −4, or −8 if life support is damaged. |
| Rations | −1 per crew member. |
| Time | +1 day. |

## 4. Decisions

- **Options.** Every option has an **approach**: tactical, diplomatic, moral, scientific, crew or command. It may also carry a **condition** (shown with its reason when locked) and a **check**.
- **Checks.** Chance = 50 + (skill − difficulty) × 2, clamped to 5–95%. By default the best-qualified person performs it. The player can pick anyone else from the name under the odds: the commander or any crew member, each with their own odds. Modifiers are listed in §6 and shown in the odds tooltip.
- **Performer aftermath.** A crew member who succeeds gains +2 trust. One who fails gains +6 stress. This is the reason to trust someone other than the obvious pick.
- **Effects.** A resolution applies effects, then crew reactions. Reactions come from the scene's explicit reactions first, then from each crew member's approach affinity and personal values.
- **Records.** Every resolution writes a `DecisionRecord` (day, scene, option, summary). It appears in the journal's Decisions tab and in the "Previously…" recap. Flags set here gate later arrivals, lanes, missions, epilogues and endings.
- **Every scene has an option that is always available**, so no scene can dead-end. This is enforced by a test.

## 5. Crew

There are 8 crew. Each has skills, a background, values, trust, injury, trauma and hope. Each has one duty station:

| Duty | Effect per jump |
|------|-----------------|
| Security | Tension −2 |
| Navigation | Jump fuel −1 |
| Medical | Trauma −3, faster injury recovery; uses 2 medicine while anyone needs care. With no medicine it has no effect and a warning appears. |
| Engineering | Hull +2; field repair costs 8 salvage instead of 15 |
| Science | Scans give +3 Insight; +1 knowledge of every species |

- **Talk** once per crew member per day. It lowers stress and raises hope. Its trust gain shrinks as trust rises: +3 below 50, +2 below 65, +1 below 75, nothing from 75 up. Talking repairs trust; only deeds build devotion.
- **Approach affinity.** Each crew member likes two approaches and dislikes two (+2, +1, −1, −2). No style of command pleases everyone. The crew profile lists each person's approvals and disapprovals.

  | Crew | +2 | +1 | −1 | −2 |
  |------|----|----|----|----|
  | Varro | Tactical | Command | Diplomatic | Scientific |
  | Yessa | Moral | Crew | Command | Tactical |
  | Drex | Crew | Scientific | Tactical | Command |
  | Maren | Command | Moral | Scientific | Crew |
  | Zhen | Scientific | Diplomatic | Command | Tactical |
  | Tomas | Crew | Moral | Tactical | Command |
  | Orvaine | Diplomatic | Scientific | Command | Tactical |
  | Cassara | Command | Tactical | Crew | Moral |

- **High trust is hard to hold.** At 75 or above, trust gains are halved, and trust above 75 fades by 1 every jump.
- **Trust changes performance.** A Devoted crew member (80+) gets +5% on checks they attempt. One below 40 has lost faith and gets −10%.
- **Personal missions.** Drex and Varro each have a personal side mission.
- **Recruits.** Cassara and Orvaine join through story choices.
- **Epilogues.** Each crew member has an epilogue for each story ending. Low trust or certain flags (for example, Zhen confined, Varro as witness) override it.

## 6. Ship

| Upgrade (3 levels; cost 30 / 60 / 100) | Effect per level |
|-----------------------------------------|------------------|
| Hull plating | Hull damage −15% |
| Drive core | Jump fuel −1 |
| Med bay | Medical checks +8%, trauma heals faster |
| Crew quarters | Morale +1 per jump; trust losses −20% |
| Weapons array | Combat checks +8% |
| Sensor suite | Science checks +8%; +10 credits per scan |

**Check modifiers:**

| Modifier | Effect |
|----------|--------|
| Rank | +2% per rank above 1 |
| Background specialty | +5 |
| Field scanner (science) | +10 |
| Injured performer | −15 |
| Performer devoted (trust 80+) | +5 |
| Performer has lost faith (trust below 40) | −10 |
| Weapons offline (combat) | −15 |
| Munitions below 10 (combat) | −15 |
| Empathy (diplomacy) | (empathy − 50) ÷ 10 |

**Damage states:**

| System | Effect while damaged |
|--------|----------------------|
| Engines | +2 fuel per jump |
| Life support | Drains twice as fast |
| Sensors | No scans |
| Weapons | −15% to combat checks |

Repair at a shipyard, or do a field repair with salvage.

**Safety net.** When the ship cannot move or breathe, an **emergency beacon** gives +15 fuel, +10 rations and +10 life support, at a cost of +2 days and −5 Accord standing. Simulation shows this removes every soft-lock.

## 7. Missions and map

- **Map.** 12 systems in 5 sectors, joined by 20 lanes.
  - Visibility goes hidden → unknown → charted → visited.
  - Story flags can block lanes, and the reason is always shown.
  - The route planner uses BFS and shows the fuel cost.
- **Missions.** There are 12, each in one of 6 types:
  - Main: Sealed Orders, The Listening Dark, What They Buried, Allies of Necessity, The Core.
  - Side: Signal in the Drift, Sigma's Silent Array, Vesper Fever, Chart the Frontier (five scans), The Hollow, Ghost in the Reactor (Drex), The Last Roster (Varro).
  - Steps complete on arrival, scene, flag, or after the next jump.
  - The current objective is always pinned top-left and marked on the map with a diamond.
- **Discoveries.** 16 codex entries, unlocked by scans, scenes and arrivals.
- **Random events.** 14 transit events, such as a fever outbreak, a deserter's lifepod, a Keth'ari challenge or a sealed supply cache. On an arrival with no scripted scene there is a 65% chance of one, at most every 2 jumps, never in Chapter 5, and each fires at most once per campaign. (Chapter 5 averages 1–2 jumps, ending in the scripted arrival at Accord Prime, so the finale stays focused.) That is about 1–2 per playthrough, so replays differ.

## 8. Inventory

Inventory is small on purpose (brief rule 8):

- 9 items. Each has one use, stated on its card: med kit heals and reduces trauma; repair kit restores hull; field scanner gives +10 to science checks and +10 salvage per scan; and so on.
- 8 trade-post wares.
- Salvage is the only crafting currency, used for field repairs and sold for credits.

## 9. Endings

| Ending | How to reach it |
|--------|-----------------|
| **Accord hero** | Hand over the core and sign the silence order. |
| **The truth** | Broadcast the core's message (needs the decoded fragments). |
| **Roughneck legend** | Refuse and take the crew out (needs high trust). |
| *Lost ship* | Hull reaches 0. |
| *Mutiny* | Average trust is below 30 when you jump. A decision that drops it below 30 only warns ("mutiny brewing"), leaving a chance to talk the crew round first. Below 40, every jump report warns, the crew strip reads MUTINY RISK, and below 30 the jump planner says a jump now means mutiny. |
| *Stranded* | Life support or rations at 0 for 3 jumps (arriving at a trade post does not count). |

## 10. UI system

- **Tokens** live in `ui/theme.dart`:
  - `C` for colours. Cyan is interactive, amber is objective and story, green is good, red is danger, violet is side content.
  - `T` for the type scale: Rajdhani for display, IBM Plex Sans for body, IBM Plex Mono for numbers. 12 px minimum.
  - `Space` for spacing (4/8/12/16/24/32).
- **Bridge layout.**
  - Wide (≥1180 px): top bar with gauges; left column for objective, side missions and recent events; centre map; right column for location and jump planner; crew strip along the bottom.
  - Under 1180 px: one stacked column.
- **Overlays** follow a priority order: recap → travel report → hails → result → scene. Only one shows at a time. Each takes keyboard focus: Enter or Space continues, and 1–9 choose an option.
- **Panels** (Journal J, Crew C, Ship S, Trade T, Settings) are `ModalFrame`s. Esc closes them. A story scene closes any open panel, so it is never hidden.
- **Feedback.** ChangeChips appear for every change in a value, toasts for notices, and a sound for every action. Reduced motion and fast text are honoured everywhere.

## 11. Onboarding

- Title, then setup (name, background, departure, where departure is the difficulty), then a short intro, then the bridge.
- The game's title lives in `lib/app/brand.dart`. The final name is not yet chosen; `dart run tool/rename.dart "New Title"` changes it everywhere players see it.
- On the bridge, a 4-step orientation covers the objective card, navigating, the crew and decisions. It can be skipped and is never shown again.
- Locked options and blocked lanes always say why. Check odds show before you commit.

## 12. Saving

- **Autosave** after every action to `stz.save.v1`, with the previous save kept in `.bak`. A corrupt save falls back to the backup.
- **Chapter checkpoint.** A checkpoint is saved at each chapter change and powers "Restart chapter".
- **Settings** are stored separately and survive "New game".
