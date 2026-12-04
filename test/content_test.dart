// Validates that every piece of authored content references things that exist,
// so a typo in an id can never produce a broken mission or an empty scene.

import 'package:flutter_test/flutter_test.dart';
import 'package:starship_frontier/content/codex.dart';
import 'package:starship_frontier/content/crew.dart';
import 'package:starship_frontier/content/galaxy.dart';
import 'package:starship_frontier/content/missions.dart';
import 'package:starship_frontier/content/story.dart';
import 'package:starship_frontier/core/rules.dart';

Iterable<Eff> _effectsOfOption(Option o) sync* {
  if (o.outcome != null) yield* o.outcome!.effects;
  if (o.check != null) {
    yield* o.check!.success.effects;
    yield* o.check!.failure.effects;
  }
}

Iterable<Cond> _flatten(Cond? c) sync* {
  if (c == null) return;
  yield c;
  if (c is All) {
    for (final x in c.conds) {
      yield* _flatten(x);
    }
  }
  if (c is AnyOf) {
    for (final x in c.conds) {
      yield* _flatten(x);
    }
  }
  if (c is Not) yield* _flatten(c.cond);
}

List<String> _checkEffect(Eff e, String where) {
  final errs = <String>[];
  switch (e) {
    case StartMission(:final mission) || FailMission(:final mission):
      if (!kMissions.containsKey(mission)) errs.add('$where: unknown mission $mission');
    case GiveItem(:final item) || TakeItem(:final item):
      if (!kItems.containsKey(item)) errs.add('$where: unknown item $item');
    case Discover(:final discovery):
      if (!kDiscoveries.containsKey(discovery)) errs.add('$where: unknown discovery $discovery');
    case Recruit(:final crewId):
      if (!kCrew.containsKey(crewId)) errs.add('$where: unknown crew $crewId');
    case Injure(:final crewId):
      if (crewId != null && !kCrew.containsKey(crewId)) errs.add('$where: unknown crew $crewId');
    case CrewEff(:final crewId):
      if (crewId != null && !kCrew.containsKey(crewId)) errs.add('$where: unknown crew $crewId');
    case BlockLane(:final a, :final b):
      if (!(kSystemById[a]?.lanes.contains(b) ?? false)) errs.add('$where: no lane $a-$b to block');
    case Reveal(:final system):
      if (!kSystemById.containsKey(system)) errs.add('$where: unknown system $system');
    case QueueScene(:final scene):
      if (!kScenes.containsKey(scene)) errs.add('$where: unknown scene $scene');
    case EndGame(:final ending):
      if (!kEndings.containsKey(ending)) errs.add('$where: unknown ending $ending');
    case SetChapter(:final chapter):
      if (chapter < 1 || chapter > kChapters.length) errs.add('$where: bad chapter $chapter');
    default:
      break;
  }
  return errs;
}

List<String> _checkCond(Cond? c, String where) => [
      for (final x in _flatten(c))
        if (x is HasItem && !kItems.containsKey(x.item))
          '$where: unknown item ${x.item}'
        else if ((x is CrewAboard && !kCrew.containsKey(x.crewId)) || (x is CrewTrust && !kCrew.containsKey(x.crewId)))
          '$where: unknown crew'
        else if (x is MissionIs && !kMissions.containsKey(x.mission))
          '$where: unknown mission ${x.mission}',
    ];

void main() {
  test('scene ids are unique and every scene has a usable option', () {
    final ids = <String>{};
    for (final s in kScenes.values) {
      expect(ids.add(s.id), isTrue, reason: 'duplicate ${s.id}');
      expect(s.options, isNotEmpty, reason: s.id);
      // At least one option must always be available, so no scene can lock the player.
      final free = s.options.where((o) => o.requires == null && o.visibleIf == null);
      expect(free, isNotEmpty, reason: '${s.id} has no always-available option');
      final optIds = s.options.map((o) => o.id).toSet();
      expect(optIds.length, s.options.length, reason: '${s.id} duplicate option ids');
      if (s.speaker != null && s.speaker == s.speaker!.toLowerCase()) {
        expect(kCrew.containsKey(s.speaker), isTrue, reason: '${s.id} speaker ${s.speaker}');
      }
    }
  });

  test('all effects and conditions reference existing content', () {
    final errs = <String>[];
    for (final s in kScenes.values) {
      errs.addAll(_checkCond(s.when, s.id));
      for (final o in s.options) {
        errs.addAll(_checkCond(o.requires, '${s.id}/${o.id}'));
        errs.addAll(_checkCond(o.visibleIf, '${s.id}/${o.id}'));
        for (final e in _effectsOfOption(o)) {
          errs.addAll(_checkEffect(e, '${s.id}/${o.id}'));
        }
        final reactions = {...?o.outcome?.reactions, ...?o.check?.success.reactions, ...?o.check?.failure.reactions};
        for (final id in reactions.keys) {
          if (!kCrew.containsKey(id)) errs.add('${s.id}/${o.id}: reaction from unknown crew $id');
        }
      }
    }
    for (final m in kMissionDefs) {
      errs.addAll(_checkCond(m.offerWhen, m.id));
      for (final e in m.rewards) {
        errs.addAll(_checkEffect(e, m.id));
      }
      if (m.offerAt != null && m.offerAt != '*' && !kSystemById.containsKey(m.offerAt)) {
        errs.add('${m.id}: unknown offerAt ${m.offerAt}');
      }
      for (final st in m.steps) {
        if (st.scene == null && st.flag == null) errs.add('${m.id}: step has no completion trigger');
        if (st.scene != null && !kScenes.containsKey(st.scene)) errs.add('${m.id}: unknown scene ${st.scene}');
        for (final a in st.at) {
          if (!kSystemById.containsKey(a)) errs.add('${m.id}: unknown system $a');
        }
      }
      for (final c in m.briefing.crew) {
        if (!kCrew.containsKey(c)) errs.add('${m.id}: briefing crew $c');
      }
    }
    for (final sys in kSystems) {
      for (final e in sys.scanEffects) {
        errs.addAll(_checkEffect(e, sys.id));
      }
      if (sys.scanScene != null && !kScenes.containsKey(sys.scanScene)) errs.add('${sys.id}: scan scene');
      if (sys.scanDiscovery != null && !kDiscoveries.containsKey(sys.scanDiscovery)) errs.add('${sys.id}: discovery');
      for (final a in sys.arrivals) {
        if (!kScenes.containsKey(a.scene)) errs.add('${sys.id}: arrival ${a.scene}');
        errs.addAll(_checkCond(a.when, sys.id));
      }
    }
    for (final it in kItemDefs) {
      for (final e in it.onUse) {
        errs.addAll(_checkEffect(e, it.id));
      }
    }
    for (final w in kWares) {
      for (final e in w.effects) {
        errs.addAll(_checkEffect(e, 'ware ${w.id}'));
      }
    }
    expect(errs, isEmpty, reason: errs.join('\n'));
  });

  test('jump lanes are symmetric and transit keys are real lanes', () {
    for (final s in kSystems) {
      for (final l in s.lanes) {
        expect(kSystemById[l]?.lanes.contains(s.id), isTrue, reason: '${s.id} -> $l');
      }
    }
    for (final key in kTransitEvents.keys) {
      final p = key.split('-');
      expect(p.length, 2, reason: key);
      expect(p[0].compareTo(p[1]) < 0, isTrue, reason: '$key is not sorted');
      expect(kSystemById[p[0]]?.lanes.contains(p[1]), isTrue, reason: key);
    }
    for (final key in kDialogue.keys) {
      expect(kSystemById.containsKey(key), isTrue, reason: key);
    }
  });

  test('every mission scene is either a step or reachable from an effect', () {
    // Scenes nobody can ever see are dead content.
    final reachable = <String>{
      for (final m in kMissionDefs)
        for (final st in m.steps)
          if (st.scene != null) st.scene!,
      for (final s in kSystems) ...[
        for (final a in s.arrivals) a.scene,
        if (s.scanScene != null) s.scanScene!,
      ],
      for (final s in kRandomPool) s.id,
      for (final s in kScenes.values)
        for (final o in s.options)
          for (final e in _effectsOfOption(o))
            if (e is QueueScene) e.scene,
    };
    final dead = kScenes.keys.where((k) => !reachable.contains(k)).toList();
    expect(dead, isEmpty, reason: 'Unreachable scenes: $dead');
  });

  test('every crew member has a full set of talk lines and an epilogue', () {
    for (final c in kCrewDefs) {
      expect(c.talk.length, 4, reason: c.id);
      expect(kEpilogueLowTrust.containsKey(c.id), isTrue, reason: c.id);
      expect(kEpilogues[c.id]?.length, 3, reason: c.id);
      expect(kApproachAffinity.containsKey(c.id), isTrue, reason: c.id);
    }
  });
}
