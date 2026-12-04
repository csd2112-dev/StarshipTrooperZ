# Starship TrooperZ: Audit and Engine Evaluation

*Baseline audited: commit `c55b199` (the state before this rebuild). Current state: branch `polish-phase1`.*

## 1. How the audit was done

I did not rely on the existing documentation. The old README was the Flutter template, and `PHASE1_AUDIT.pdf` described a planned 3D overhaul that had not started. Every finding below comes from reading the code, running the game in a browser, or measuring it:

- **Reading the code.** All 17 legacy source files (10,239 lines) were read. Six of them did almost all the work: `galaxy_map_screen.dart` (2,396 lines), `game_screen.dart` (1,283), `character_creation.dart` (1,028), `onboarding_screen.dart` (849), `title_screen.dart` (591) and `models/game_state.dart` (557).
- **Playing it.** The baseline build was played from the title screen to the first jump in a browser.
- **Measuring.** Font sizes were counted with grep. Routes, rewards and requirements were traced by hand.

## 2. Baseline vs. current

Ratings: 🟢 works and is clear · 🟡 works with gaps · 🔴 broken, missing or misleading.

| # | Area | Before | What I found in the baseline | After | What changed |
|---|------|:-----:|------------------------------|:-----:|--------------|
| 1 | **Story and narrative** | 🟡 | Strong premise and characters: the Accord, the Chithari, the Solune, Vale and the core. But the plot was spread across encounter strings with no chapters, no journal and no recap. Two film quotes were printed on the title screen. | 🟢 | 5 chapters, 35 authored scenes (14 of them random transit events), an intro, chapter briefings, a "Previously…" recap on Continue, a story journal, and an epilogue for each crew member (8 crew × 3 endings, plus overrides). The film quotes were removed. |
| 2 | **Decisions** | 🔴 | Choices mostly changed one number. Nothing was recorded, nothing was referred to later, and no crew member reacted. | 🟢 | Every resolution writes a decision record (day, scene, choice, summary). Flags gate later scenes, lanes, missions and endings. Crew react to each choice through explicit reactions, then approach affinity, then their personal values. Decisions are listed in the journal and the recap. |
| 3 | **Crew** | 🟡 | Profiles existed, but duties stacked without limit. Crew had no memory of what the player did and no personal arcs. | 🟢 | 8 crew with trust, injury, trauma and hope. Each has one duty with a real effect. Each likes two approaches and dislikes two, so no command style pleases everyone. The player picks who attempts each check; success builds that person's trust. Talk repairs trust but cannot build devotion. Trust changes check odds (+5% devoted, −10% lost faith). Drex and Varro have personal missions. Average end-of-campaign trust now ranges from 47 (obedient play) to 81 (crew-first play). |
| 4 | **Ship management** | 🟡 | Upgrades existed in the shop but several did nothing. There were no damage states. | 🟢 | Fuel, life support, rations, hull, munitions and credits are all consumed by real systems. There are 6 upgrade tracks (3 levels each), each feeding a formula. Damage states for engines, sensors, life support and weapons have visible penalties. Repair, field repair and an emergency beacon prevent soft-locks. |
| 5 | **Missions** | 🔴 | Linear chain. The Solune requirement was never checked, so the step could be skipped. No objective tracker. | 🟢 | 12 missions (5 main, 7 side) in 6 types. Steps complete on arrival, scene, flag or next jump. Objective markers show on the map. Tests prove every mission can be completed and none is offered twice. |
| 6 | **Exploration and map** | 🟡 | Every system was visible from the start, there was no fog of war, and the map had decorative paths. | 🟢 | 12 systems and 20 lanes across 5 sectors. Fog of war has four states: hidden, unknown, charted, visited. Lanes can be blocked by story with a stated reason. A route planner shows the cost. Transit events trigger on the first traversal of a lane. There are 16 discoveries. |
| 7 | **Inventory** | 🟡 | Items had no use, or effects that were never applied. | 🟢 | 9 items, each with one use explained on its card (heal, repair, check bonus, salvage bonus and so on). The trade post sells 8 wares. Nothing is stored that cannot be used. |
| 8 | **Gameplay loop and progression** | 🔴 | The loop was "jump, read text". Resources had no pressure. You could not lose. | 🟢 | Jump → upkeep → arrival scene → choose → handle consequences → trade, repair or upgrade → plan the next jump. Rank rises with each chapter. There are 3 story endings and 3 failure endings. The simulation shows real pressure with roughly 0.5% losses for a competent player. |
| 9 | **UI/UX and readability** | 🔴 | 7–10 px text across the HUD (35 uses of sizes 7–9 in the map screen). Eleven screens before any gameplay. Fake leaderboard with hard-coded names. | 🟢 | Design tokens: colours, a type scale with a 12 px minimum, and spacing. Three-column bridge with a compact layout under 1180 px. The bridge is reached in 3 screens. Every button does something. Keyboard shortcuts work throughout. |
| 10 | **Animation, effects and audio** | 🟡 | Starfield and ship animation only. No sound. | 🟢 | A move along the travel lane, a pulsing objective marker, ChangeChips for every change in a value, and toasts. 11 sound effects plus an ambient loop, with master, music and sfx sliders, mute, reduced motion and fast text. Audio cannot crash the game. |
| 11 | **Onboarding** | 🔴 | Long lore-dump screens before play. No guidance on the bridge. | 🟢 | A short intro, then a 4-step tutorial on the bridge. The objective tracker is always visible. Each locked option and blocked lane states why. Check odds are shown before you commit. |
| 12 | **Technical quality** | 🔴 | No save. Game logic mixed into widget code. No tests. | 🟢 | Pure-Dart engine separated from the UI. Autosave after every action, a backup slot and chapter checkpoints. A deterministic RNG stored in the save. 47 automated tests, including a 600-run campaign simulation. `flutter analyze` is clean. |

### Legal and IP risks (open)

These are outside the code but need a decision from the owner:

- **The name "Starship TrooperZ"** is one letter away from a well-known film and game franchise. The title is a trademark risk if the game ships commercially. **The owner has decided to rename; the new name is to be decided.** The title lives in `lib/app/brand.dart`, and `dart run tool/rename.dart "New Title"` updates every place players see it.
- **`../shipimage.jpg` and the `tie_fighter` reference art** are third-party designs. Neither is used by the rebuilt game. Keep them out of any build.
- **Film quotes** have been removed from the title screen.

## 3. Engine evaluation

**Requirements** came from the brief and the audit:

- Text-heavy scenes with high readability.
- A 2D strategic map.
- Panels and forms.
- Save and load.
- Web as the primary target, Windows as secondary.
- A small team.
- Reuse of the existing Dart code and assets where possible.

| Criterion | **Flutter (current)** | Godot 4 | Unity 6 | Three.js / web stack |
|-----------|------------------|---------|---------|----------------------|
| Text and UI quality | Excellent: real layout, fonts, accessibility | Good; its UI system is weaker for dense text | Good with UI Toolkit; verbose | Excellent with HTML/CSS |
| 2D map and effects | CustomPainter is enough for a node map and particles | Excellent | Excellent | Good |
| 3D (if ever needed) | Weak | Good | Excellent | Good |
| Web build | First-class; one command | Works, but the build is large and threading is limited | Heavy WebGL builds and slow load | Native |
| Reuse of existing work | Full: Dart, assets, team knowledge | Rewrite in GDScript or C# | Rewrite in C# | Rewrite in TypeScript |
| Testing | `flutter test`: unit, widget and simulation | GUT; adequate | Test runner; adequate | Jest or Vitest |
| Migration cost | **None** | ~3–5 weeks to reach parity | ~4–6 weeks plus licensing | ~3–4 weeks |

**Decision: stay on Flutter.**

- The game is a narrative strategy RPG. It is built mostly from text, panels and a node map, which is Flutter's strength.
- The weak points in the audit came from the architecture, not the engine: logic inside widgets, no data model, no save. All of them could be fixed in place.
- Moving engines would have cost weeks before anything improved for the player. Rule 10 says not to rebuild without weighing that cost.

**When to reconsider.** The trigger is real-time 3D (ship combat, walkable interiors). At that point, Godot is the best value: it is free, its web export is acceptable, and its 2D and 3D are strong. The core engine has no Flutter dependencies (`lib/core`, `lib/content`), so it could be ported rule for rule or kept as the authority behind a new front end.
