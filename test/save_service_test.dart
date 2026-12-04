import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:starship_frontier/core/engine.dart';
import 'package:starship_frontier/core/model.dart';
import 'package:starship_frontier/services/save_service.dart';

void main() {
  Future<SaveService> open([Map<String, Object> v = const {}]) async {
    SharedPreferences.setMockInitialValues(v);
    return SaveService(await SharedPreferences.getInstance());
  }

  GameState game(String name) => GameEngine.newGame(name: name, background: Background.civicOfficer, departure: Departure.vektaraStation, seed: 1);

  test('save and load round-trip', () async {
    final s = await open();
    expect(s.hasSave, isFalse);
    await s.save(game('Ada'));
    expect(s.hasSave, isTrue);
    expect(s.load()!.commanderName, 'Ada');
    expect(s.describe(), contains('Ada'));
  });

  test('a corrupt save falls back to the previous one', () async {
    final s = await open();
    await s.save(game('First'));
    await s.save(game('Second'));
    await s.prefs.setString('stz.save.v1', '{not json');
    expect(s.load()!.commanderName, 'First');
  });

  test('checkpoints are separate from the autosave', () async {
    final s = await open();
    await s.saveCheckpoint(game('Checkpoint'));
    await s.save(game('Latest'));
    expect(s.loadCheckpoint()!.commanderName, 'Checkpoint');
    expect(s.load()!.commanderName, 'Latest');
    await s.clear();
    expect(s.hasSave, isFalse);
    expect(s.loadCheckpoint(), isNull);
  });

  test('settings persist and tolerate bad data', () async {
    final s = await open({'stz.settings.v1': 'garbage'});
    expect(s.loadSettings().master, 0.8);
    await s.saveSettings(Settings(master: 0.3, muted: true, tutorialDone: true));
    final back = s.loadSettings();
    expect(back.master, 0.3);
    expect(back.muted, isTrue);
    expect(back.tutorialDone, isTrue);
  });
}
