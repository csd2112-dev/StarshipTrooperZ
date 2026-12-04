# Starship TrooperZ: QA Report

*Branch `polish-phase1` · Flutter 3.35.3 · checked on 2026-12-04.*

## Summary

| Check | Result |
|-------|--------|
| `flutter analyze` | No issues |
| `flutter test` | **50 / 50 pass** |
| Campaign simulation | 750 full campaigns, **0 soft-locks**, all 3 story endings and the mutiny ending reachable, all 14 random events fire |
| Browser playtests (release web build) | Every screen and phase exercised, **0 console errors** |
| Save safety | Autosave, backup fallback, chapter checkpoints and legacy-id tolerance are all tested |

**Verdict:** the game can be played from start to finish, can be won, and can be lost. Every mission can be completed. The remaining items are tuning and polish, not blockers.

## 1. Automated tests

| File | Tests | What it guarantees |
|------|------:|--------------------|
| `content_test.dart` | 5 | Scene ids are unique. Every scene has a usable option. Every effect and condition points at content that exists. Lanes are symmetric. Every mission scene can be reached. Every crew member has full talk lines and an epilogue. |
| `engine_test.dart` | 35 | Chapter 1 setup. Background and departure modifiers. Mission progression, including the immediate trigger when you are already at the location. Transit events fire once. One crew member per station. Fuel formula. Story-gated and hidden systems. BFS routes. Locked options. Odds clamping. Determinism. All 3 failure endings and their warnings. The trade-post grace stop. The beacon. Prices that react to the story. Scans. Items. The medic's supply use. The munitions penalty. Talk limits. Trust from approaches. A path through the blockade with no allies. JSON round-trip. Unknown scene ids are skipped. Talk gains shrink at high trust. High trust fades per jump. Devoted and faithless modifiers. Every performer is offered, best first. The chosen performer attempts the check and gains trust or stress. Mutiny only on a jump, with a warning first; talking the crew round averts it. |
| `save_service_test.dart` | 4 | Round-trip save. A corrupt save falls back to the backup. The checkpoint is kept separate from the autosave. Bad settings data is tolerated. |
| `widget_smoke_test.dart` | 5 | Full flow from title to first jump. A scene closes any open panel. Continue shows the recap, **Enter dismisses it**, and **C then opens the crew panel** (regression tests for both focus bugs). **Choosing a different performer** from the menu changes the odds, and a number key resolves the option with that performer. The narrow layout does not overflow. |
| `campaign_sim_test.dart` | 1 | 5 bot styles × 150 seeded runs through the real engine (see §2). Fails if any random event can never fire, or if a harsh commander can never lose the crew. |

Run it with: `flutter test`. The simulation's statistics are printed when you add `--reporter expanded`.

## 2. Campaign simulation

Five bots play complete campaigns with seeded randomness across all three departures:

- **random**: makes any legal choice.
- **obedient**: always follows Accord orders.
- **truthSeeker**: pursues what the core is saying.
- **crewFirst**: puts the crew first.
- **harsh**: by-the-book orders, and never talks to the crew unless an objective requires it.

| Bot | Accord hero | The truth | Roughneck legend | Lost |
|-----|-----:|-----:|-----:|-----:|
| random | 44 | 18 | 88 | 0 |
| obedient | 149 | 0 | 0 | 1 |
| truthSeeker | 0 | 150 | 0 | 0 |
| crewFirst | 0 | 0 | 148 | 2 |
| harsh | 145 | 0 | 0 | 5 mutiny |
| **Total** | **338** | **168** | **236** | **3 stranded, 5 mutiny** |

- **Winning runs** average 14.9 in-game days and 11.4 jumps; Chapter 5 takes 1–2 of them.
- **Missions:** about 9.4 completed per run.
- **Random events:** about 1.1 per run, drawn from 14; every event fired in 37–77 of the 750 runs.
- **Soft-locks:** 0. A soft-lock means no legal action can move the game forward.
- **Losses:** 8 of 750 runs. 3 were *stranded* in Chapters 4 and 5 after skipping resupply; 5 were *mutinies*, all by the harsh commander in Chapter 4.

**Crew trust** (average across the crew):

| Bot | Chapter 3 | End of campaign | Crew below 50 at the end | Devoted crew at the end |
|-----|----------:|----------------:|-------------------------:|------------------------:|
| obedient | 53 | 47 | 3.3 | 1.0 |
| random | 63 | 62 | 1.5 | 0.9 |
| truthSeeker | 70 | 74 | 0.0 | 1.0 |
| crewFirst | 80 | 81 | 0.0 | 3.3 |
| harsh | 49 | 41 | 3.4 | 1.0 |

Before the trust rebalance every style ended between 52 and 91 and most crew were devoted. Now obedient play leaves about three crew uneasy or worse, with low-trust epilogues to match, and only crew-first play keeps most of the crew devoted. A harsh commander who never talks to the crew loses the ship to mutiny in about 3% of runs, always after warnings; no other style does.

**Resource pressure** (lowest value reached per run; 10th percentile / median):

| Bot | Fuel | Rations | Life support | Hull | Trust |
|-----|------|---------|--------------|------|-------|
| random | 4 / 19 | 5 / 39 | 56 / 68 | 38 / 58 | 47 / 54 |
| obedient | 14 / 31 | 19 / 34 | 36 / 56 | 47 / 65 | 35 / 45 |
| truthSeeker | 4 / 24 | 16 / 32 | 36 / 56 | 53 / 65 | 54 / 57 |
| crewFirst | 12 / 29 | 16 / 33 | 40 / 56 | 53 / 65 | 54 / 57 |

**What this shows:**

- Each bot style lands on the ending you would expect, so decisions really do decide the outcome.
- Fuel and rations get tight, but a player who reads the warnings survives. Rule 7 (no meaningless decisions) and rule 6 (no missions that cannot be completed) are both met.

## 3. Browser playtests

All playtests used the release web build (`flutter build web --release`). They were driven by Playwright and checked by screenshot, at 1440×900 and 1000×760. Mid-campaign states were loaded with `tool/make_save.dart`.

**Screens covered:**

- Title, with and without a save.
- Setup and intro.
- Chapter 1 bridge, tutorial, first decision and result.
- Crew panel, talk and duty assignment.
- Jump, travel report and hails.
- Chapter 3 bridge.
- Performer picker: opening it, choosing Maren over Varro, and resolving the check with her (Keth'ari challenge).
- Crew profile with approvals, disapprovals and trust effects on checks.
- Journal: Story, Missions, Decisions and Codex tabs.
- Ship, Cargo and Commander tabs.
- Trade and shipyard.
- Settings.
- Chapter 5 recap, blockade and High Director scene.
- Ending with epilogues.
- Narrow layout.

### Defects found by playtesting and fixed

| # | Defect | Fix |
|---|--------|-----|
| 1 | A story scene could fire while the crew panel was open. The panel kept focus, so a key press chose an option the player never saw. | Scenes now close any open panel. Scene keys only work when the scene's route is current. A widget test covers this. |
| 2 | **Enter and number keys did nothing on the recap, report, hail and scene overlays.** The bridge's own `autofocus` took focus first, and Flutter ignores a later `autofocus`. | Added the `GrabFocus` widget, which requests focus explicitly when it appears. A widget test now dismisses the recap with Enter (it fails on the old code). |
| 3 | Continue showed a stale recap: the backup was written before the main save. | The main slot is now written first. Tested. |
| 4 | Talk lines showed doubled quotation marks. | Removed the extra wrapping. |
| 5 | Toast timers could fire after the bridge was disposed. | Timers are cancelled in `dispose`. |
| 6 | Layout overflows: tag chips, long key/value rows, and a toast paint crash (rounded corners with mixed border colours). | Text is now flexible, long values stack, and the toast uses a uniform border. |
| 7 | "Piloting check" hints were attached to engineering (tech) rolls, which the engineer performs. | Hints now describe the engineering roll the player actually sees. |
| 8 | A web build with missing asset manifests (404s). | An incremental-build quirk. Always run `rm -rf build/web` before `flutter build web`. |
| 9 | The performer menu closed the instant it opened. The bridge closed every route while a scene was pending, and a dropdown menu is a route. | Panels now close only when a **new** scene arrives. A widget test opens the menu and picks a performer. |
| 10 | The performer menu was cramped and inherited the menu theme's wide letter spacing. | Taller rows, normal spacing, a check mark on the current pick. |
| 11 | After an overlay closed, bridge shortcuts (J, C, S, T) stopped working until the next click. Fix #2 moved focus into overlays, and focus did not come back. | The bridge reclaims focus whenever no overlay is showing. The recap test now presses C after dismissing the recap and expects the crew panel. |

### Balance changes from testing

- **First pass: no bot ever lost.** Upkeep was raised, transit hazards were made harsher, and the medic now uses supplies.
- **Risk of soft-locks.** Added the emergency beacon and the one-time grace stop when limping into a trade post.

## 4. Known issues and risks

| Severity | Issue | Recommendation |
|----------|-------|----------------|
| 🔴 Legal | The title "Starship TrooperZ" is close to an existing franchise. **The owner has decided to rename; the new name is to be decided.** `../shipimage.jpg` and the `tie_fighter` reference art are third-party designs. | Choose the name, then run `dart run tool/rename.dart "New Title"`. Neither image is used in the build; keep it that way. |
| 🟡 Audio | The 12 sound files are a synthesized placeholder set. | Replace them with produced audio. The filenames and the `Sfx` enum stay the same. |

## 5. How to verify

```bash
cd starship_frontier
flutter analyze
flutter test
rm -rf build/web && flutter build web --release --no-wasm-dry-run
dart run tool/make_save.dart 4          # prints a Chapter 4 save as JSON (for loading into localStorage)
dart run tool/make_save.dart 3 5 --scene s_fever   # the same, with a chosen scene pending
```
