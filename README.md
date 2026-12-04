# Starship TrooperZ

A narrative sci-fi exploration RPG built with Flutter, for the web and Windows. You command the *ACV Meridian* across a fogged frontier and decide what to do with an alien core the Accord wants silenced. Your crew remember every choice you make.

## Run

```bash
flutter pub get
flutter run -d chrome          # or -d windows
```

Release web build. Always clean first, because incremental builds can drop the asset manifests:

```bash
rm -rf build/web && flutter build web --release --no-wasm-dry-run
```

## Test

```bash
flutter analyze
flutter test                                        # 50 tests, including a 750-run campaign simulation
flutter test test/campaign_sim_test.dart --reporter expanded   # also prints the balance statistics
```

## Layout

| Path | Contents |
|------|----------|
| `lib/core` | Pure-Dart model, rules and `GameEngine`. No Flutter imports. |
| `lib/content` | Galaxy, scenes, missions, crew, items and epilogues, written as data. |
| `lib/services` | Save (autosave, backup, checkpoints, settings) and audio. |
| `lib/app` | `GameController`: the UI's only route into the engine. |
| `lib/ui`, `lib/screens` | Design tokens, widgets, panels and screens. |
| `tool/` | `make_save.dart` (generates a mid-campaign save for QA) and the Blender sprite render script. |
| `docs/` | [Audit and engine evaluation](docs/AUDIT.md) · [Design blueprint](docs/DESIGN.md) · [QA report](docs/QA_REPORT.md) |

## Adding content

1. Add a `Scene` in `lib/content/scenes_*.dart`, using `Cond` and `Eff` from `lib/core/rules.dart`.
2. Hook it up through a mission step, an `Arrival` in `galaxy.dart`, or a `QueueScene` effect.
3. Run `flutter test`. `content_test.dart` rejects unknown ids, scenes that cannot be reached, and scenes with no usable option.

## Renaming the game

The final title is still to be decided. The current name is close to an existing franchise, so rename before any public release:

```bash
dart run tool/rename.dart "New Title"
```

This updates `lib/app/brand.dart` (used by every screen), the browser tab and web manifest, the Windows window title, the pubspec description and this README's heading. Package and folder names (`starship_frontier`) are not shown to players and stay as they are.
