import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:starship_frontier/app/brand.dart';
import 'package:starship_frontier/app/game_controller.dart';
import 'package:starship_frontier/core/model.dart';
import 'package:starship_frontier/main.dart';
import 'package:starship_frontier/services/audio_service.dart';
import 'package:starship_frontier/services/save_service.dart';

Future<GameController> _controller({Map<String, Object> prefs = const {}}) async {
  SharedPreferences.setMockInitialValues(prefs);
  final saves = SaveService(await SharedPreferences.getInstance());
  final settings = Settings(reduceMotion: true, tutorialDone: true);
  return GameController(saves: saves, audio: AudioService(settings, silent: true), settings: settings);
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.pump(const Duration(milliseconds: 120));
  }
}

void main() {
  testWidgets('title → setup → intro → first decision → first jump', (t) async {
    t.view.physicalSize = const Size(1440, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);

    final ctl = await _controller();
    await t.pumpWidget(StarshipApp(controller: ctl));
    await _settle(t);

    expect(find.text(kGameTitle.toUpperCase()), findsOneWidget);
    expect(find.text('CONTINUE'), findsNothing, reason: 'no save yet');
    await t.tap(find.text('NEW CAMPAIGN'));
    await _settle(t);

    await t.enterText(find.byType(TextField), 'Rook');
    await t.tap(find.text('Xenodata Analyst'));
    await t.tap(find.text('BEGIN'));
    await _settle(t);
    expect(ctl.phase, Phase.intro);
    expect(ctl.gs.commanderName, 'Rook');

    await t.tap(find.text('SKIP INTRO'));
    await _settle(t);
    expect(ctl.phase, Phase.bridge);

    // The first story scene is waiting.
    expect(find.text('What do you do?'.toUpperCase()), findsOneWidget);
    final firstOption = ctl.engine.optionsFor(ctl.engine.currentScene!).firstWhere((v) => !v.locked).option;
    await t.tap(find.text(firstOption.label));
    await _settle(t);
    expect(find.text('CONTINUE'), findsOneWidget);
    await t.tap(find.text('CONTINUE'));
    await _settle(t);
    expect(ctl.engine.currentScene, isNull);

    // Talk to a crew member through the crew panel.
    await t.tap(find.byTooltip('Crew (C)'));
    await _settle(t);
    await t.tap(find.text('TALK'));
    await _settle(t);
    expect(ctl.gs.flags, contains('talked_crew'));
    await t.tap(find.byTooltip('Close (Esc)'));
    await _settle(t);

    // Jump to Relay Sigma from the planner.
    final before = ctl.gs.jumps;
    await t.ensureVisible(find.text('JUMP').first);
    await _settle(t);
    await t.tap(find.text('JUMP').first);
    await _settle(t);
    expect(ctl.gs.jumps, before + 1);
    expect(find.textContaining('JUMP COMPLETE'), findsOneWidget);
    await t.tap(find.text('CONTINUE'));
    await _settle(t);

    // Autosaved: a fresh controller can continue.
    expect(ctl.saves!.hasSave, isTrue);
    expect(ctl.saves!.load()!.jumps, ctl.gs.jumps);
  });

  testWidgets('a story scene triggered inside a panel closes the panel', (t) async {
    t.view.physicalSize = const Size(1440, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);

    final ctl = await _controller();
    ctl.newGame(name: 'Ash', background: Background.civicOfficer, departure: Departure.vektaraStation);
    // Resolve the orders and jump to Relay without talking first.
    ctl.resolve(ctl.engine.optionsFor(ctl.engine.currentScene!).first.option.id);
    ctl.travel('relay');
    ctl.engine.gs.pendingScenes.clear();
    ctl.takeHails();
    ctl.go(Phase.bridge);
    await t.pumpWidget(StarshipApp(controller: ctl));
    await _settle(t);

    await t.tap(find.byTooltip('Crew (C)'));
    await _settle(t);
    expect(find.text('TALK'), findsOneWidget);
    await t.tap(find.text('TALK'));
    await _settle(t);
    // Talking completes the step; the Relay scene fires and the panel closes.
    expect(ctl.engine.currentScene?.id, 's_core_wakes');
    expect(find.text('TALK'), findsNothing);
    expect(find.textContaining('WHAT DO YOU DO'), findsOneWidget);
  });

  testWidgets('the player can choose who attempts a check', (t) async {
    t.view.physicalSize = const Size(1440, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);

    final ctl = await _controller();
    ctl.newGame(name: 'Ash', background: Background.civicOfficer, departure: Departure.vektaraStation);
    ctl.engine.gs.pendingScenes
      ..clear()
      ..add('s_raiders');
    ctl.go(Phase.bridge);
    await t.pumpWidget(StarshipApp(controller: ctl));
    await _settle(t);

    final opt = ctl.engine.optionsFor(ctl.engine.currentScene!).firstWhere((v) => v.odds != null && !v.locked);
    final best = opt.odds!.by;
    // Pick someone other than the best-qualified performer.
    final other = ctl.engine.candidates(opt.option.check!).firstWhere((c) => c.by != best);
    final checks = ctl.engine.optionsFor(ctl.engine.currentScene!).where((v) => v.odds != null && !v.locked).toList();
    await t.tap(find.byTooltip('Choose who attempts this').at(checks.indexOf(checks.firstWhere((v) => v.option.id == opt.option.id))));
    await _settle(t);
    expect(best, isNotEmpty);
    await t.tap(find.text(other.by).last);
    await _settle(t);
    expect(find.text('${other.chance}%'), findsWidgets);

    // The keyboard choice uses the picked performer too.
    final index = ctl.engine.optionsFor(ctl.engine.currentScene!).indexWhere((v) => v.option.id == opt.option.id);
    await t.sendKeyEvent(LogicalKeyboardKey(LogicalKeyboardKey.digit1.keyId + index));
    await _settle(t);
    expect(find.textContaining('check by ${other.by}'), findsOneWidget);
  });

  testWidgets('continue restores a saved campaign', (t) async {
    t.view.physicalSize = const Size(1280, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);

    final first = await _controller();
    first.newGame(name: 'Vega', background: Background.medtechSpecialist, departure: Departure.kavethTransit);
    first.resolve(first.engine.optionsFor(first.engine.currentScene!).first.option.id);
    final saved = first.saves!.prefs.getString('stz.save.v1')!;

    final ctl = await _controller(prefs: {'stz.save.v1': saved});
    await t.pumpWidget(StarshipApp(controller: ctl));
    await _settle(t);
    expect(find.text('CONTINUE'), findsOneWidget);
    expect(find.textContaining('Cmdr. Vega'), findsOneWidget);
    await t.tap(find.text('CONTINUE'));
    await _settle(t);
    expect(ctl.phase, Phase.bridge);
    expect(ctl.gs.commanderName, 'Vega');
    // Returning players get a recap of the story so far.
    expect(find.text('PREVIOUSLY'), findsOneWidget);
    // The keyboard reaches the overlay even though the bridge holds focus.
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await _settle(t);
    expect(find.text('PREVIOUSLY'), findsNothing);
    // ...and returns to the bridge afterwards: shortcuts still work.
    await t.sendKeyEvent(LogicalKeyboardKey.keyC);
    await _settle(t);
    expect(find.text('TALK'), findsOneWidget, reason: 'C should open the crew panel after the recap closes');
  });

  testWidgets('bridge works on a narrow window', (t) async {
    t.view.physicalSize = const Size(900, 760);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);

    final ctl = await _controller();
    ctl.newGame(name: 'Ash', background: Background.vanguardConscript, departure: Departure.vektaraStation);
    ctl.go(Phase.bridge);
    await t.pumpWidget(StarshipApp(controller: ctl));
    await _settle(t);
    expect(t.takeException(), isNull);
    expect(find.textContaining('WHAT DO YOU DO'), findsOneWidget);
  });
}
