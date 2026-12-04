import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:starship_frontier/content/galaxy.dart';
import 'package:starship_frontier/content/story.dart';
import 'package:starship_frontier/core/engine.dart';
import 'package:starship_frontier/core/model.dart';
import 'package:starship_frontier/core/rules.dart';

GameEngine _newEngine({Background bg = Background.civicOfficer, Departure dep = Departure.vektaraStation, int seed = 7}) =>
    GameEngine(GameEngine.newGame(name: 'Hale', background: bg, departure: dep, seed: seed));

/// Resolves the current scene with the first unlocked option.
Resolution _resolveFirst(GameEngine e) {
  final s = e.currentScene!;
  final v = e.optionsFor(s).firstWhere((v) => !v.locked);
  return e.resolve(v.option.id);
}

void main() {
  group('new game', () {
    test('starts chapter 1 with orders pending and a full crew on duty', () {
      final e = _newEngine();
      final gs = e.gs;
      expect(gs.chapter, 1);
      expect(gs.location, 'vektara');
      expect(gs.missions['m1_sealed_orders']?.status, MissionStatus.active);
      expect(e.currentScene?.id, 's_oslo_orders');
      expect(gs.aliveCrew.length, 5);
      for (final d in Duty.values) {
        expect(gs.onDuty(d), isNotNull, reason: d.name);
      }
      expect(gs.hasItem('core'), isTrue);
    });

    test('background and departure modify starting state', () {
      final civic = _newEngine(bg: Background.civicOfficer).gs;
      expect(civic.stat(Stat.authority), 75);
      expect(civic.res(Resource.credits), 90);
      final scarred = _newEngine(bg: Background.vanguardConscript, dep: Departure.dustholdOutpost).gs;
      expect(scarred.res(Resource.hull), 65);
      expect(scarred.res(Resource.fuel), 60);
      expect(scarred.stat(Stat.resolve), 80);
    });
  });

  group('chapter 1 flow', () {
    test('orders, talk, jump to relay completes the mission and starts chapter 2', () {
      final e = _newEngine();
      expect(e.travelBlock('relay'), isNotNull, reason: 'must resolve the scene first');
      _resolveFirst(e);
      final obj = e.mainObjective!;
      expect(obj.step.flag, 'talked_crew');
      e.talk('zhen');
      expect(e.mainObjective!.step.at, ['relay']);
      expect(e.travelBlock('relay'), isNull);
      final report = e.travel('relay');
      expect(report.fuelCost, 5, reason: 'helm on duty saves 1 fuel');
      expect(e.currentScene?.id, 's_core_wakes');
      final r = _resolveFirst(e);
      expect(e.gs.missions['m1_sealed_orders']!.status, MissionStatus.completed);
      expect(e.gs.chapter, 2);
      expect(e.gs.missions['m2_listening']?.status, MissionStatus.active);
      expect(r.notices.any((n) => n.kind == NoticeKind.chapter), isTrue);
      expect(e.gs.decisions.length, 2);
    });

    test('a step whose location you are already at triggers immediately', () {
      final e = _newEngine();
      _resolveFirst(e);
      e.travel('relay');
      // m1 step 2 is not done, so the relay scene does not fire yet.
      expect(e.currentScene, isNull);
      e.talk('varro');
      expect(e.currentScene?.id, 's_core_wakes');
    });
  });

  group('rules', () {
    test('transit events fire only on the first traversal of a lane', () {
      final e = _newEngine();
      _resolveFirst(e);
      e.talk('maren');
      final first = e.travel('drift');
      expect(first.transit, isNotEmpty);
      final second = e.travel('vektara');
      expect(second.transit, isEmpty);
    });

    test('one crew member per duty station', () {
      final e = _newEngine();
      e.assignDuty('varro', Duty.navigation);
      expect(e.gs.onDuty(Duty.navigation)?.id, 'varro');
      expect(e.gs.crewById('maren')!.duty, isNull);
      expect(e.gs.crew.where((c) => c.duty == Duty.navigation).length, 1);
    });

    test('jump cost reflects helm, drive core and engine damage', () {
      final e = _newEngine();
      expect(e.jumpCost, 5);
      e.assignDuty('maren', null);
      expect(e.jumpCost, 6);
      e.gs.upgrades[Upgrade.driveCore] = 2;
      expect(e.jumpCost, 4);
      e.gs.damaged.add(ShipSystem.engines);
      expect(e.jumpCost, 6);
      e.gs.upgrades[Upgrade.driveCore] = 3;
      e.gs.damaged.clear();
      e.assignDuty('maren', Duty.navigation);
      expect(e.jumpCost, 2, reason: 'floor of 2');
    });

    test('Accord Prime is sealed until passage is secured', () {
      final e = _newEngine();
      e.gs.pendingScenes.clear();
      e.gs.location = 'vanguard';
      expect(e.travelBlock('accordprime'), contains('blockade'));
      e.gs.flags.add('passage_secured');
      expect(e.travelBlock('accordprime'), isNull);
    });

    test('hidden systems cannot be reached until revealed', () {
      final e = _newEngine();
      e.gs.pendingScenes.clear();
      e.gs.location = 'deadzone';
      expect(e.destinations.contains('hollow'), isFalse);
      expect(e.visibility('hollow'), MapVisibility.hidden);
      e.gs.revealedExtra.add('hollow');
      expect(e.destinations.contains('hollow'), isTrue);
      expect(e.travelBlock('hollow'), isNull);
    });

    test('route planner finds the shortest open path', () {
      final e = _newEngine();
      expect(e.route('wreckfield'), ['relay', 'wreckfield']);
      expect(e.route('accordprime'), isNull, reason: 'gated');
      expect(e.route('hollow'), isNull, reason: 'hidden');
      e.gs.flags.add('passage_secured');
      expect(e.route('accordprime')!.length, 4);
    });

    test('locked options cannot be chosen', () {
      final e = _newEngine();
      e.gs.pendingScenes
        ..clear()
        ..add('s_vale');
      e.gs.counters['core'] = 0;
      final views = e.optionsFor(e.currentScene!);
      final broadcast = views.firstWhere((v) => v.option.id == 'broadcast');
      expect(broadcast.locked, isTrue);
      expect(broadcast.lockReason, contains('core fragments'));
      expect(() => e.resolve('broadcast'), throwsStateError);
    });

    test('check odds are clamped and use the best crew member', () {
      final e = _newEngine();
      const easy = Check(Skill.combat, 0, success: Outcome('a'), failure: Outcome('b'));
      const hard = Check(Skill.combat, 100, success: Outcome('a'), failure: Outcome('b'));
      expect(e.odds(easy).chance, 95);
      expect(e.odds(hard).chance, 5);
      expect(e.odds(easy).by, 'Varro');
      e.gs.crewById('varro')!.injured = true;
      const mid = Check(Skill.combat, 70, success: Outcome('a'), failure: Outcome('b'));
      expect(e.odds(mid).modifiers.any((m) => m.contains('injured')) || e.odds(mid).by != 'Varro', isTrue);
    });

    test('a seeded campaign is deterministic', () {
      String run() {
        final e = _newEngine(seed: 99);
        _resolveFirst(e);
        e.talk('zhen');
        e.travel('drift');
        e.travel('relay');
        while (e.currentScene != null) {
          _resolveFirst(e);
        }
        return jsonEncode(e.gs.toJson());
      }

      expect(run(), run());
    });

    test('hull failure ends the game', () {
      final e = _newEngine();
      _resolveFirst(e);
      e.talk('zhen');
      e.gs.setRes(Resource.hull, 3);
      e.gs.travelledLanes.clear();
      e.travel('drift'); // debris on this lane costs 5 hull
      expect(e.gs.endingId, 'lost_ship');
      expect(e.gs.isOver, isTrue);
      expect(e.isVictory, isFalse);
      expect(e.travelBlock('vektara'), isNotNull);
    });

    test('running out of supplies gives warnings before stranding', () {
      final e = _newEngine();
      _resolveFirst(e);
      e.talk('zhen');
      e.gs.setRes(Resource.rations, 0);
      e.gs.setRes(Resource.fuel, 100);
      // Lanes already travelled: no supply caches to rescue the crew.
      e.gs.travelledLanes.addAll(kTransitEvents.keys);
      // Drift and the Deadzone have no trade post, so there is no last-chance stop.
      final r1 = e.travel('drift');
      e.gs.pendingScenes.clear();
      expect(r1.notices.any((n) => n.kind == NoticeKind.warning), isTrue);
      expect(e.gs.isOver, isFalse);
      e.travel('deadzone');
      e.gs.pendingScenes.clear();
      expect(e.gs.isOver, isFalse);
      e.travel('drift');
      expect(e.gs.endingId, anyOf('stranded', 'mutiny'));
    });

    test('limping into a trade post gives one last chance to resupply', () {
      final e = _newEngine();
      _resolveFirst(e);
      e.talk('zhen');
      e.gs.travelledLanes.addAll(kTransitEvents.keys);
      e.gs.setRes(Resource.rations, 0);
      e.gs.criticalStreak = 2;
      e.travel('relay');
      expect(e.gs.isOver, isFalse);
      e.gs.pendingScenes.clear();
      expect(e.buy('rations').ok, isTrue);
    });

    test('emergency beacon prevents a fuel soft-lock', () {
      final e = _newEngine();
      e.gs.pendingScenes.clear();
      e.gs.setRes(Resource.fuel, 1);
      e.gs.setRes(Resource.credits, 0);
      expect(e.needsBeacon, isTrue);
      expect(e.travelBlock('relay'), contains('fuel'));
      final r = e.emergencyBeacon();
      expect(r.ok, isTrue);
      expect(e.travelBlock('relay'), isNull);
    });

    test('trade prices respond to story flags', () {
      final e = _newEngine();
      e.gs.location = 'relay';
      expect(e.price(100), 100);
      e.gs.flags.add('pol_friend');
      expect(e.price(100), 80);
      e.gs.location = 'wreckfield';
      e.gs.flags.add('moxen_hostile');
      expect(e.price(100), 150);
      expect(e.salvageRate, 1);
    });

    test('scanning logs a discovery once and drives the survey mission', () {
      final e = _newEngine();
      _resolveFirst(e);
      expect(e.offers.any((m) => m.id == 'side_survey'), isTrue);
      e.acceptMission('side_survey');
      final r = e.scan();
      expect(r.ok, isTrue);
      expect(e.gs.discoveries, contains('d_vektara'));
      expect(e.scan().ok, isFalse, reason: 'already scanned');
      for (final s in ['relay', 'drift', 'deadzone', 'wreckfield']) {
        e.gs.location = s;
        e.gs.pendingScenes.clear();
        e.scan();
      }
      expect(e.gs.missions['side_survey']!.status, MissionStatus.completed);
    });

    test('items: repair kit fixes a system and is consumed', () {
      final e = _newEngine();
      e.gs.items['repair_kit'] = 1;
      expect(e.itemBlock('repair_kit'), isNull, reason: 'hull 85 is below maximum');
      e.gs.setRes(Resource.hull, 100);
      expect(e.itemBlock('repair_kit'), isNotNull);
      e.gs.damaged.add(ShipSystem.sensors);
      expect(e.itemBlock('repair_kit'), isNull);
      e.useItem('repair_kit');
      expect(e.gs.damaged, isEmpty);
      expect(e.gs.hasItem('repair_kit'), isFalse);
    });

    test('the medic spends supplies, and cannot treat without them', () {
      final e = _newEngine();
      _resolveFirst(e);
      e.talk('zhen');
      e.gs.travelledLanes.addAll(kTransitEvents.keys);
      e.gs.crewById('varro')!.trauma = 30;
      final med = e.gs.res(Resource.medicine);
      e.travel('relay');
      e.gs.pendingScenes.clear();
      expect(e.gs.res(Resource.medicine), med - 2);
      expect(e.gs.crewById('varro')!.trauma, 27);
      e.gs.setRes(Resource.medicine, 0);
      final r = e.travel('vektara');
      expect(e.gs.crewById('varro')!.trauma, 27);
      expect(r.notices.any((n) => n.text.contains('out of supplies')), isTrue);
    });

    test('low munitions hurt combat odds', () {
      final e = _newEngine();
      const c = Check(Skill.combat, 70, success: Outcome('a'), failure: Outcome('b'));
      final full = e.odds(c).chance;
      e.gs.setRes(Resource.ammo, 5);
      expect(e.odds(c).chance, full - 15);
    });

    test('talking raises trust once per day', () {
      final e = _newEngine();
      final before = e.gs.crewById('drex')!.loyalty;
      final a = e.talk('drex');
      final b = e.talk('drex');
      expect(a.counted, isTrue);
      expect(b.counted, isFalse);
      expect(e.gs.crewById('drex')!.loyalty, before + 3);
    });

    test('decisions shift crew trust through approach preferences', () {
      final e = _newEngine();
      e.gs.pendingScenes
        ..clear()
        ..add('s_cress');
      final r = e.resolve('accept');
      expect(r.reactions.any((x) => x.crewId == 'zhen' && x.trust < 0), isTrue);
      expect(e.gs.crewAboard('cassara'), isTrue);
      expect(e.gs.flags, contains('passage_secured'));
    });

    test('refusing every ally still leaves a path through the blockade', () {
      final e = _newEngine();
      e.gs.chapter = 4;
      e.gs.pendingScenes.clear();
      e.gs.location = 'vanguard';
      e.gs.visited.add('vanguard');
      e.gs.pendingScenes.add('s_cress');
      e.resolve('refuse');
      expect(e.localEncounters.map((s) => s.id), contains('s_cress'));
      e.meet('s_cress');
      e.resolve('accept');
      expect(e.travelBlock('accordprime'), isNull);
    });
  });

  group('save', () {
    test('state round-trips through JSON without loss', () {
      final e = _newEngine();
      _resolveFirst(e);
      e.talk('zhen');
      e.travel('relay');
      _resolveFirst(e);
      e.gs.damaged.add(ShipSystem.weapons);
      e.gs.crewById('drex')!.injured = true;
      final json = jsonEncode(e.gs.toJson());
      final back = GameState.fromJson(jsonDecode(json) as Map<String, dynamic>);
      expect(jsonEncode(back.toJson()), json);
      // A reloaded game continues identically (same RNG stream).
      final a = GameEngine(e.gs);
      final b = GameEngine(back);
      a.gs.pendingScenes.clear();
      b.gs.pendingScenes.clear();
      a.travel('wreckfield');
      b.travel('wreckfield');
      expect(jsonEncode(b.gs.toJson()), jsonEncode(a.gs.toJson()));
    });

    test('unknown scene ids from an older save are skipped', () {
      final e = _newEngine();
      e.gs.pendingScenes.insert(0, 's_removed_scene');
      expect(e.currentScene?.id, 's_oslo_orders');
    });
  });

  group('mutiny', () {
    void setTrust(GameEngine e, int v) {
      for (final c in e.gs.aliveCrew) {
        c.loyalty = v;
      }
    }

    test('a decision that breaks trust warns but does not end the game', () {
      final e = _newEngine();
      setTrust(e, 20);
      final r = _resolveFirst(e);
      expect(e.gs.isOver, isFalse);
      expect(r.notices.any((n) => n.text.startsWith('MUTINY BREWING')), isTrue);
      expect(e.mutinyImminent, isTrue);
    });

    test('jumping with trust below the threshold ends in mutiny', () {
      final e = _newEngine();
      e.gs.pendingScenes.clear();
      setTrust(e, GameEngine.mutinyTrust - 5);
      e.travel('drift');
      expect(e.gs.endingId, 'mutiny');
    });

    test('talking the crew round before the jump averts it, with a warning', () {
      final e = _newEngine();
      e.gs.pendingScenes.clear();
      setTrust(e, GameEngine.mutinyTrust - 2);
      for (final c in e.gs.aliveCrew) {
        e.talk(c.id);
      }
      expect(e.mutinyImminent, isFalse);
      final r = e.travel('drift');
      expect(e.gs.isOver, isFalse);
      expect(r.notices.any((n) => n.text.startsWith('Mutiny risk')), isTrue);
    });
  });

  group('trust and performers', () {
    const mid = Check(Skill.combat, 50, success: Outcome('a'), failure: Outcome('b'));

    test('talk repairs trust but cannot build devotion', () {
      expect(GameEngine.talkTrustGain(30), 3);
      expect(GameEngine.talkTrustGain(60), 2);
      expect(GameEngine.talkTrustGain(70), 1);
      expect(GameEngine.talkTrustGain(80), 0);
      final e = _newEngine();
      e.gs.crewById('drex')!.loyalty = 80;
      e.talk('drex');
      expect(e.gs.crewById('drex')!.loyalty, 80);
    });

    test('very high trust fades a little each jump', () {
      final e = _newEngine();
      e.gs.pendingScenes.clear();
      e.gs.crewById('zhen')!.loyalty = 90;
      e.gs.crewById('drex')!.loyalty = 60;
      e.travel('drift');
      expect(e.gs.crewById('zhen')!.loyalty, lessThan(90));
      expect(e.gs.crewById('drex')!.loyalty, greaterThanOrEqualTo(55));
    });

    test('devoted crew try harder; crew who lost faith do not', () {
      final e = _newEngine();
      const hard = Check(Skill.combat, 85, success: Outcome('a'), failure: Outcome('b'));
      final varro = e.gs.crewById('varro')!;
      varro.loyalty = 60;
      final base = e.oddsFor(hard, 'varro').chance;
      expect(base, inInclusiveRange(20, 80)); // well inside the clamp
      varro.loyalty = 85;
      expect(e.oddsFor(hard, 'varro').chance, base + 5);
      varro.loyalty = 30;
      expect(e.oddsFor(hard, 'varro').chance, base - 10);
      expect(e.oddsFor(hard, 'varro').modifiers.join(), contains('lost faith'));
    });

    test('every candidate is offered, best first, commander included', () {
      final e = _newEngine();
      final c = e.candidates(mid);
      expect(c.length, e.gs.aliveCrew.length + 1);
      expect(c.map((o) => o.performerId), contains(GameEngine.commander));
      for (var i = 1; i < c.length; i++) {
        expect(c[i - 1].chance, greaterThanOrEqualTo(c[i].chance));
      }
      expect(e.odds(mid).performerId, c.first.performerId);
    });

    test('the chosen performer attempts the check and lives with the result', () {
      for (var seed = 1; seed < 12; seed++) {
        final e = _newEngine(seed: seed);
        e.gs.pendingScenes
          ..clear()
          ..add('s_raiders');
        final zhen = e.gs.crewById('zhen')!;
        zhen.loyalty = 50;
        final fearBefore = zhen.fear;
        final opt = kScenes['s_raiders']!.options.firstWhere((o) => o.check != null);
        final r = e.resolve(opt.id, performer: 'zhen');
        expect(r.check!.performerId, 'zhen');
        expect(r.check!.by, e.crewName('zhen'));
        if (r.check!.passed) {
          expect(zhen.loyalty, greaterThan(50 - 3)); // +2 for the task, minus any approach dislike
          expect(r.changes.any((c) => c.label == 'Zhen trust' && c.delta == 2), isTrue);
        } else {
          expect(zhen.fear, greaterThanOrEqualTo(fearBefore + 6 - 3));
        }
      }
    });
  });
}
