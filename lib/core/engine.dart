// GameEngine: every rule of the game lives here, operating on a GameState.
// Pure Dart (no Flutter) so it is fully unit-testable and simulation-friendly.
//
// Each public action clears the change/notice buffers, mutates the state, and
// returns a result object the UI renders (consequence chips, toasts, reports).

import '../content/codex.dart';
import '../content/crew.dart';
import '../content/galaxy.dart';
import '../content/missions.dart';
import '../content/story.dart';
import 'model.dart';
import 'rules.dart';

// ─── Result types ─────────────────────────────────────────────────────────────

enum NoticeKind { mission, chapter, rank, discovery, crew, warning, info }

class Notice {
  final NoticeKind kind;
  final String text;
  const Notice(this.kind, this.text);
  @override
  String toString() => '[${kind.name}] $text';
}

class CheckOdds {
  final int chance;
  final String by; // display name of the performer
  final String performerId; // a crew id, or GameEngine.commander
  final int skillValue;
  final List<String> modifiers;
  const CheckOdds(this.chance, this.by, this.skillValue, this.modifiers, {this.performerId = GameEngine.commander});
}

class OptionView {
  final Option option;
  final bool locked;
  final String? lockReason;
  final CheckOdds? odds;
  const OptionView(this.option, {this.locked = false, this.lockReason, this.odds});
}

class CheckResult {
  final Skill skill;
  final int chance;
  final int roll;
  final bool passed;
  final String by;
  final String performerId;
  const CheckResult(this.skill, this.chance, this.roll, this.passed, this.by, {this.performerId = GameEngine.commander});
}

class ReactionView {
  final String crewId;
  final String name;
  final String line;
  final int trust;
  const ReactionView(this.crewId, this.name, this.line, this.trust);
}

class ActionResult {
  final bool ok;
  final String? error;
  final String? text;
  final List<Change> changes;
  final List<Notice> notices;
  const ActionResult({this.ok = true, this.error, this.text, this.changes = const [], this.notices = const []});
  const ActionResult.fail(String this.error)
      : ok = false,
        text = null,
        changes = const [],
        notices = const [];
}

class Resolution extends ActionResult {
  final String sceneTitle;
  final String choice;
  final CheckResult? check;
  final List<ReactionView> reactions;
  const Resolution({
    required this.sceneTitle,
    required this.choice,
    required String super.text,
    required super.changes,
    required super.notices,
    required this.reactions,
    this.check,
  });
}

class TransitView {
  final TransitEvent event;
  final bool avoided;
  final List<Change> changes;
  const TransitView(this.event, this.avoided, this.changes);
}

class TravelReport extends ActionResult {
  final String from;
  final String to;
  final int fuelCost;
  final List<TransitView> transit;
  const TravelReport({
    required this.from,
    required this.to,
    required this.fuelCost,
    required this.transit,
    required super.changes,
    required super.notices,
  });
}

class Objective {
  final Mission mission;
  final MissionStep step;
  final int stepIndex;
  const Objective(this.mission, this.step, this.stepIndex);
}

class TalkResult extends ActionResult {
  final String line;
  final bool counted; // false if already talked today (no trust gain)
  const TalkResult(this.line, this.counted, {super.changes, super.notices});
}

class EpilogueLine {
  final String crewId;
  final String name;
  final String text;
  const EpilogueLine(this.crewId, this.name, this.text);
}

class EndingReport {
  final Ending ending;
  final bool victory;
  final List<EpilogueLine> epilogues;
  final Map<String, String> stats;
  const EndingReport(this.ending, this.victory, this.epilogues, this.stats);
}

enum MapVisibility { hidden, unknown, charted, visited }

// ─── Engine ───────────────────────────────────────────────────────────────────

class GameEngine {
  final GameState gs;
  GameEngine(this.gs);

  final List<Change> _changes = [];
  final List<Notice> _notices = [];

  void _begin() {
    _changes.clear();
    _notices.clear();
  }

  List<Change> _takeChanges() => List.of(_changes);
  List<Notice> _takeNotices() => List.of(_notices);

  static const storyEndings = {'accord_hero', 'the_truth', 'roughneck_legend'};

  // ── New game ──

  static GameState newGame({
    required String name,
    String callsign = '',
    required Background background,
    required Departure departure,
    int? seed,
  }) {
    final gs = GameState(
      commanderName: name.trim().isEmpty ? 'Hale' : name.trim(),
      callsign: callsign.trim(),
      background: background,
      departure: departure,
      rngState: (seed ?? DateTime.now().microsecondsSinceEpoch) & 0x7fffffff,
    );
    gs.resources.addAll({
      Resource.hull: 85,
      Resource.fuel: 90,
      Resource.oxygen: 100,
      Resource.rations: 80,
      Resource.credits: 60,
      Resource.ammo: 40,
      Resource.medicine: 30,
      Resource.salvage: 0,
    });
    gs.stats.addAll({
      Stat.resolve: 50,
      Stat.empathy: 50,
      Stat.authority: 50,
      Stat.reputation: 0,
      Stat.insight: 0,
      Stat.tension: 20,
    });
    for (final s in Species.values) {
      gs.knowledge[s] = 5;
    }
    for (final d in kCrewDefs.where((d) => d.startsAboard)) {
      gs.crew.add(newCrewMember(d)..duty = d.preferredDuty);
    }

    void addRes(Resource r, int d) => gs.setRes(r, gs.res(r) + d);
    void addStat(Stat s, int d) => gs.setStat(s, gs.stat(s) + d);

    switch (background) {
      case Background.vanguardConscript:
        addStat(Stat.resolve, 20);
        addStat(Stat.authority, 10);
        addRes(Resource.ammo, 15);
        for (final c in gs.crew.where((c) => kCrew[c.id]!.status == CrewStatus.civilian)) {
          c.fear += 10;
        }
      case Background.civicOfficer:
        addStat(Stat.authority, 25);
        addStat(Stat.reputation, 15);
        addStat(Stat.empathy, -10);
        addRes(Resource.credits, 30);
        for (final c in gs.crew.where((c) => kCrew[c.id]!.status == CrewStatus.civilian)) {
          c.loyalty -= 5;
        }
      case Background.medtechSpecialist:
        addStat(Stat.empathy, 25);
        addRes(Resource.medicine, 20);
        addStat(Stat.resolve, -5);
      case Background.xenodataAnalyst:
        for (final s in Species.values) {
          gs.knowledge[s] = gs.knowledge[s]! + 15;
        }
        addStat(Stat.empathy, 10);
    }

    switch (departure) {
      case Departure.vektaraStation:
        break;
      case Departure.kavethTransit:
        gs.setRes(Resource.rations, 50);
        gs.setStat(Stat.tension, 40);
        addRes(Resource.medicine, 10);
      case Departure.dustholdOutpost:
        gs.setRes(Resource.hull, 65);
        gs.setRes(Resource.fuel, 60);
        addRes(Resource.ammo, 20);
        addRes(Resource.salvage, 15);
        addStat(Stat.resolve, 10);
    }

    gs.items['core'] = 1;
    gs.visited.add(gs.location);
    gs.addLog(LogKind.story, 'Commander ${gs.commanderName} took command of the ACV Meridian at Vektara Station.');
    final e = GameEngine(gs);
    e._startMission('m1_sealed_orders', silent: true);
    return gs;
  }

  // ── Text ──

  String render(String text) => text
      .replaceAll('{name}', gs.commanderName)
      .replaceAll('{core}', coreStatusLine(gs.counter('core')));

  String crewName(String id) => kCrew[id]?.shortName ?? id;

  // ── Map ──

  StarSystemDef get here => kSystemById[gs.location]!;

  bool isRevealed(String id) => !kSystemById[id]!.hidden || gs.revealedExtra.contains(id);

  MapVisibility visibility(String id) {
    if (!isRevealed(id)) return MapVisibility.hidden;
    if (gs.visited.contains(id)) return MapVisibility.visited;
    for (final v in gs.visited) {
      if (kSystemById[v]!.lanes.contains(id)) return MapVisibility.charted;
    }
    return MapVisibility.unknown;
  }

  bool laneBlocked(String a, String b) => gs.blockedLanes.contains(GameState.laneKey(a, b));

  int get jumpCost {
    var c = 6 - gs.upgrade(Upgrade.driveCore);
    final helm = gs.onDuty(Duty.navigation);
    if (helm != null && !helm.injured) c -= 1;
    if (gs.damaged.contains(ShipSystem.engines)) c += 2;
    return c < 2 ? 2 : c;
  }

  /// Why the ship cannot jump to [dest] right now, or null if it can.
  String? travelBlock(String dest) {
    if (gs.isOver) return 'The voyage is over.';
    if (gs.pendingScenes.isNotEmpty) return 'Resolve the current situation first.';
    if (dest == gs.location) return 'You are already here.';
    if (!here.lanes.contains(dest)) return 'No jump lane connects to that system.';
    if (!isRevealed(dest)) return 'Unknown destination.';
    if (laneBlocked(gs.location, dest)) return 'This route has been closed to you.';
    if (dest == 'accordprime' && !kAccordPrimeGate.test(gs)) return kAccordPrimeGate.reason;
    if (gs.res(Resource.fuel) < jumpCost) return 'Not enough fuel. The jump needs $jumpCost.';
    return null;
  }

  List<String> get destinations => [
        for (final l in here.lanes)
          if (isRevealed(l)) l,
      ];

  /// Shortest known route from the current system to [dest] (excluding the
  /// start), using revealed, open lanes. Null if unreachable.
  List<String>? route(String dest) {
    if (dest == gs.location) return const [];
    final prev = <String, String>{};
    final queue = [gs.location];
    final seen = {gs.location};
    while (queue.isNotEmpty) {
      final cur = queue.removeAt(0);
      for (final n in kSystemById[cur]!.lanes) {
        if (!isRevealed(n) || laneBlocked(cur, n) || !seen.add(n)) continue;
        if (n == 'accordprime' && !kAccordPrimeGate.test(gs)) continue;
        prev[n] = cur;
        if (n == dest) {
          final path = <String>[n];
          var p = cur;
          while (p != gs.location) {
            path.insert(0, p);
            p = prev[p]!;
          }
          return path;
        }
        queue.add(n);
      }
    }
    return null;
  }

  // ── Travel ──

  TravelReport travel(String dest) {
    final block = travelBlock(dest);
    if (block != null) throw StateError(block);
    _begin();
    final from = gs.location;
    final cost = jumpCost;
    _addRes(Resource.fuel, -cost);
    gs.day += 1;
    gs.jumps += 1;

    // Upkeep
    _addRes(Resource.oxygen, gs.damaged.contains(ShipSystem.lifeSupport) ? -8 : -4);
    _addRes(Resource.rations, -gs.aliveCrew.length);
    _applyDuties();
    _driftMorale();

    // Transit events fire the first time a lane is travelled.
    final transit = <TransitView>[];
    final key = GameState.laneKey(from, dest);
    if (gs.travelledLanes.add(key)) {
      for (final ev in kTransitEvents[key] ?? const <TransitEvent>[]) {
        final avoided = ev.avoidedBy != null && gs.hasItem(ev.avoidedBy!);
        final start = _changes.length;
        if (!avoided) _applyAll(ev.effects);
        transit.add(TransitView(ev, avoided, _changes.sublist(start)));
        if (!avoided) _changes.removeRange(start, _changes.length);
      }
    }

    _arrive(dest);
    _checkLoss(afterJump: true);
    return TravelReport(
      from: from,
      to: dest,
      fuelCost: cost,
      transit: transit,
      changes: _takeChanges(),
      notices: _takeNotices(),
    );
  }

  void _applyDuties() {
    CrewMember? active(Duty d) {
      final c = gs.onDuty(d);
      return c == null || c.injured ? null : c;
    }

    if (active(Duty.security) != null) _addStat(Stat.tension, -2);
    if (active(Duty.engineering) != null) _addRes(Resource.hull, 2);
    if (active(Duty.science) != null) {
      for (final s in Species.values) {
        gs.knowledge[s] = ((gs.knowledge[s] ?? 0) + 1).clamp(0, 100);
      }
    }
    var medic = active(Duty.medical);
    final medBay = gs.upgrade(Upgrade.medBay);
    // The medic needs supplies to treat anyone.
    if (medic != null && gs.aliveCrew.any((c) => c.injured || c.trauma > 0)) {
      if (gs.res(Resource.medicine) >= 2) {
        _addRes(Resource.medicine, -2);
      } else {
        medic = null;
        _notice(NoticeKind.warning, 'The med bay is out of supplies. Injured crew are not being treated.');
      }
    }
    for (final c in gs.aliveCrew) {
      if (medic != null && c.trauma > 0) c.trauma = (c.trauma - 3 - medBay).clamp(0, 100);
      if (c.injured) {
        final chance = (medic != null ? 45 : 15) + medBay * 15;
        if (gs.nextRandom(100) < chance) {
          c.injured = false;
          _notice(NoticeKind.crew, '${crewName(c.id)} has recovered from their injuries.');
        }
      }
    }
  }

  void _driftMorale() {
    final crew = gs.aliveCrew;
    final q = gs.upgrade(Upgrade.crewQuarters);
    // The strain of the voyage: very high trust fades unless deeds renew it.
    for (final c in crew) {
      if (c.loyalty > highTrust) c.loyalty -= 1;
    }
    if (gs.res(Resource.rations) == 0) {
      for (final c in crew) {
        c.hope = (c.hope - 6).clamp(0, 100);
        _shiftLoyalty(c, -3);
      }
      _notice(NoticeKind.warning, 'The crew is starving. Morale and trust are falling every jump.');
    } else if (q > 0) {
      for (final c in crew) {
        c.hope = (c.hope + q).clamp(0, 100);
      }
    }
    if (gs.res(Resource.oxygen) < 15) {
      for (final c in crew) {
        c.fear = (c.fear + 5).clamp(0, 100);
      }
      _notice(NoticeKind.warning, 'Life support is critical. The crew is frightened.');
    }
    if (gs.avgStress >= 60) _addStat(Stat.tension, 3);
    if (gs.stat(Stat.tension) >= 70) {
      for (final c in crew) {
        _shiftLoyalty(c, -1);
      }
      _notice(NoticeKind.warning, 'Crew tension is high. Trust is eroding. Talk to your crew, or post someone to Security.');
    }
    if (gs.avgMorale < 25) {
      for (final c in crew) {
        _shiftLoyalty(c, -2);
      }
    }
  }

  void _arrive(String dest) {
    gs.location = dest;
    final first = gs.visited.add(dest);
    if (first) {
      if (kDialogue.containsKey(dest) && dest != 'vektara') gs.pendingDialogues.add(dest);
      _gainXp(5);
    }
    final queuedBefore = gs.pendingScenes.length;

    // Scenes scheduled "after the next jump".
    for (final s in List.of(gs.afterJump)) {
      _queue(s);
    }
    gs.afterJump.clear();

    // Mission steps at this system.
    for (final o in objectives()) {
      final st = o.step;
      if (st.scene != null && !st.afterJump && st.at.contains(dest)) _queue(st.scene!);
    }

    // Authored arrivals.
    for (final a in kSystemById[dest]!.arrivals) {
      if (a.when != null && !a.when!.test(gs)) continue;
      if (!a.repeat && gs.seenScenes.contains(a.scene)) continue;
      _queue(a.scene);
    }

    // Random event, only if nothing scripted is happening.
    if (gs.pendingScenes.length == queuedBefore && gs.chapter < 5 && gs.jumps - gs.lastEventJump >= 2) {
      if (gs.nextRandom(100) < randomEventChance) {
        final pool = kRandomPool.where((s) => !gs.seenScenes.contains(s.id) && (s.when?.test(gs) ?? true)).toList();
        if (pool.isNotEmpty) {
          final total = pool.fold<int>(0, (a, s) => a + s.weight);
          var r = gs.nextRandom(total);
          for (final s in pool) {
            r -= s.weight;
            if (r < 0) {
              _queue(s.id);
              gs.lastEventJump = gs.jumps;
              break;
            }
          }
        }
      }
    }
  }

  /// Chance (%) of a random event on a quiet arrival, at most every 2 jumps.
  static const randomEventChance = 65;

  void _queue(String sceneId) {
    if (!gs.pendingScenes.contains(sceneId)) gs.pendingScenes.add(sceneId);
  }

  /// Scenes at the current system that can be replayed on demand (e.g. an ally
  /// the player turned down earlier).
  List<Scene> get localEncounters => [
        for (final a in here.arrivals)
          if (a.repeat && (a.when?.test(gs) ?? true) && !gs.pendingScenes.contains(a.scene)) kScenes[a.scene]!,
      ];

  ActionResult meet(String sceneId) {
    if (!localEncounters.any((s) => s.id == sceneId)) return const ActionResult.fail('No one here to meet.');
    _queue(sceneId);
    return const ActionResult();
  }

  /// Hails from systems reached for the first time; clears the queue.
  List<DialogueLine> takeHails() {
    final out = [for (final id in gs.pendingDialogues) ...?kDialogue[id]];
    gs.pendingDialogues.clear();
    return out;
  }

  // ── Scenes and decisions ──

  Scene? get currentScene {
    while (gs.pendingScenes.isNotEmpty) {
      final s = kScenes[gs.pendingScenes.first];
      if (s != null) return s;
      gs.pendingScenes.removeAt(0); // unknown id from an old save
    }
    return null;
  }

  List<OptionView> optionsFor(Scene scene) => [
        for (final o in scene.options)
          if (o.visibleIf == null || o.visibleIf!.test(gs))
            OptionView(
              o,
              locked: o.requires != null && !o.requires!.test(gs),
              lockReason: o.requires == null ? null : failReason(o.requires!, gs),
              odds: o.check == null ? null : odds(o.check!),
            ),
      ];

  /// Performer id meaning "the commander does it personally".
  static const commander = 'commander';

  /// Trust bands that change how hard a crew member tries for you.
  static const devotedTrust = 80, faithlessTrust = 40;

  /// The best available performer's odds (what the game picks by default).
  CheckOdds odds(Check c) => candidates(c).first;

  /// Odds for the commander and every crew member aboard, best first.
  List<CheckOdds> candidates(Check c) {
    final all = [oddsFor(c, commander), for (final m in gs.aliveCrew) oddsFor(c, m.id)];
    all.sort((a, b) => b.chance != a.chance ? b.chance - a.chance : (a.performerId == commander ? 1 : 0) - (b.performerId == commander ? 1 : 0));
    return all;
  }

  /// Odds if [performerId] (a crew id or [commander]) takes this check.
  CheckOdds oddsFor(Check c, String performerId) {
    final mods = <String>[];
    var chance = 0;
    void mod(int v, String label) {
      if (v == 0) return;
      chance += v;
      mods.add('$label ${v > 0 ? '+' : '−'}${v.abs()}%');
    }

    final String by;
    final int value;
    final m = performerId == commander ? null : gs.crewById(performerId);
    if (m == null || !m.alive) {
      by = 'You';
      value = 35 + (gs.background.bonusSkill == c.skill ? 15 : 0);
      chance = 50 + (value - c.difficulty) * 2;
    } else {
      by = crewName(m.id);
      value = m.skill(c.skill);
      chance = 50 + (value - c.difficulty) * 2;
      if (m.injured) mod(-15, '$by injured');
      if (m.loyalty >= devotedTrust) mod(5, '$by devoted to you');
      if (m.loyalty < faithlessTrust) mod(-10, '$by has lost faith');
    }

    mod((gs.rank - 1) * 2, 'Command rank');
    if (gs.background.bonusSkill == c.skill) mod(5, gs.background.label);
    switch (c.skill) {
      case Skill.combat:
        mod(gs.upgrade(Upgrade.weaponsArray) * 8, 'Weapons Array');
        if (gs.damaged.contains(ShipSystem.weapons)) mod(-15, 'Weapons offline');
        if (gs.res(Resource.ammo) < 10) mod(-15, 'Munitions low');
      case Skill.medical:
        mod(gs.upgrade(Upgrade.medBay) * 8, 'Med Bay');
      case Skill.science:
        mod(gs.upgrade(Upgrade.sensorSuite) * 8, 'Sensor Suite');
        if (gs.hasItem('field_scanner')) mod(10, 'Deep-Field Scanner');
      case Skill.diplomacy:
        mod((gs.stat(Stat.empathy) - 50) ~/ 10, 'Empathy');
      case Skill.tech:
        break;
    }
    return CheckOdds(chance.clamp(5, 95), by, value, mods, performerId: m == null || !m.alive ? commander : m.id);
  }

  /// Resolve an option. For a check, [performer] picks who attempts it (a crew
  /// id or [commander]); by default the best-qualified person does.
  Resolution resolve(String optionId, {String? performer}) {
    final scene = currentScene;
    if (scene == null) throw StateError('No scene to resolve');
    final view = optionsFor(scene).where((v) => v.option.id == optionId).firstOrNull;
    if (view == null) throw ArgumentError('Unknown option $optionId');
    if (view.locked) throw StateError('Option locked: ${view.lockReason}');
    final opt = view.option;
    _begin();

    Outcome outcome;
    CheckResult? check;
    if (opt.check != null) {
      final o = performer == null ? view.odds! : oddsFor(opt.check!, performer);
      final roll = gs.nextRandom(100);
      final passed = roll < o.chance;
      check = CheckResult(opt.check!.skill, o.chance, roll, passed, o.by, performerId: o.performerId);
      outcome = passed ? opt.check!.success : opt.check!.failure;
    } else {
      outcome = opt.outcome!;
    }

    gs.pendingScenes.remove(scene.id);
    gs.seenScenes.add(scene.id);
    _applyAll(outcome.effects);
    _gainXp(check == null ? 5 : (check.passed ? 12 : 6));
    if (check != null && check.performerId != commander) _performerAftermath(check);

    // Crew reactions: explicit lines first, then quiet approach preferences.
    final reactions = <ReactionView>[];
    for (final e in outcome.reactions.entries) {
      final c = gs.crewById(e.key);
      if (c == null || !c.alive) continue;
      _shiftLoyalty(c, e.value.trust);
      c.memories.add('${scene.id}:${opt.id}');
      reactions.add(ReactionView(c.id, crewName(c.id), e.value.line, e.value.trust));
    }
    for (final c in gs.aliveCrew) {
      if (outcome.reactions.containsKey(c.id)) continue;
      final d = kApproachAffinity[c.id]?[opt.approach] ?? 0;
      if (d == 0) continue;
      _shiftLoyalty(c, d);
      reactions.add(ReactionView(c.id, crewName(c.id), d > 0 ? 'approves of this.' : 'disapproves.', d));
    }

    final summary = outcome.journal ?? opt.label;
    gs.decisions.add(DecisionRecord(
      sceneId: scene.id,
      optionId: opt.id,
      day: gs.day,
      chapter: gs.chapter,
      title: scene.title,
      choice: opt.label,
      summary: summary,
      checkPassed: check?.passed,
    ));
    gs.addLog(LogKind.story, summary);

    _onSceneResolved(scene.id);
    _checkFlagSteps();
    _checkLoss(afterJump: false);

    return Resolution(
      sceneTitle: scene.title,
      choice: opt.label,
      text: render(outcome.text),
      changes: _takeChanges(),
      notices: _takeNotices(),
      reactions: reactions,
      check: check,
    );
  }

  // ── Missions ──

  List<Objective> objectives() {
    final list = <Objective>[];
    for (final e in gs.missions.entries) {
      if (e.value.status != MissionStatus.active) continue;
      final m = kMissions[e.key];
      if (m == null || e.value.step >= m.steps.length) continue;
      list.add(Objective(m, m.steps[e.value.step], e.value.step));
    }
    list.sort((a, b) {
      final am = a.mission.type == MissionType.main ? 0 : 1;
      final bm = b.mission.type == MissionType.main ? 0 : 1;
      return am != bm ? am - bm : a.mission.chapter - b.mission.chapter;
    });
    return list;
  }

  Objective? get mainObjective {
    final o = objectives();
    return o.isNotEmpty && o.first.mission.type == MissionType.main ? o.first : null;
  }

  /// Systems marked on the map for active objectives.
  Map<String, bool> get objectiveMarkers {
    final m = <String, bool>{};
    for (final o in objectives()) {
      for (final s in o.step.at) {
        if (!isRevealed(s)) continue;
        m[s] = (m[s] ?? false) || o.mission.type == MissionType.main;
      }
    }
    return m;
  }

  List<Mission> get offers => [
        for (final m in kMissionDefs)
          if (m.offerAt != null &&
              (m.offerAt == '*' || m.offerAt == gs.location) &&
              !gs.missions.containsKey(m.id) &&
              (m.offerWhen?.test(gs) ?? true))
            m,
      ];

  ActionResult acceptMission(String id) {
    if (!offers.any((m) => m.id == id)) return const ActionResult.fail('That mission is not available here.');
    _begin();
    _startMission(id);
    _checkFlagSteps();
    return ActionResult(changes: _takeChanges(), notices: _takeNotices());
  }

  void _startMission(String id, {bool silent = false}) {
    final m = kMissions[id];
    if (m == null || gs.missions.containsKey(id)) return;
    gs.missions[id] = MissionProgress(startedDay: gs.day);
    if (!silent) {
      _changes.add(Change('New mission: ${m.title}', 0, good: true));
      _notice(NoticeKind.mission, 'New mission: ${m.title}');
    }
    gs.addLog(LogKind.mission, 'Mission started: ${m.title}.');
    _activateStep(id);
  }

  void _activateStep(String id) {
    final m = kMissions[id]!;
    final p = gs.missions[id]!;
    if (p.status != MissionStatus.active) return;
    if (p.step >= m.steps.length) {
      _completeMission(id);
      return;
    }
    final st = m.steps[p.step];
    if (st.flag != null && gs.flags.contains(st.flag)) {
      _advance(id);
      return;
    }
    if (st.scene != null) {
      if (st.afterJump) {
        if (!gs.afterJump.contains(st.scene)) gs.afterJump.add(st.scene!);
      } else if (st.at.isEmpty || st.at.contains(gs.location)) {
        _queue(st.scene!);
      }
    }
  }

  void _advance(String id) {
    final m = kMissions[id]!;
    final p = gs.missions[id]!;
    p.step += 1;
    if (p.step >= m.steps.length) {
      _completeMission(id);
    } else {
      _notice(NoticeKind.mission, '${m.title}: ${m.steps[p.step].objective}');
      _activateStep(id);
    }
  }

  void _completeMission(String id) {
    final m = kMissions[id]!;
    final p = gs.missions[id]!;
    if (p.status != MissionStatus.active) return;
    p.status = MissionStatus.completed;
    _changes.add(Change('Mission complete: ${m.title}', 0, good: true));
    _notice(NoticeKind.mission, 'Mission complete: ${m.title}');
    gs.addLog(LogKind.mission, 'Mission complete: ${m.title}.');
    _applyAll(m.rewards);
  }

  void _onSceneResolved(String sceneId) {
    for (final o in objectives()) {
      if (o.step.scene == sceneId && o.step.flag == null) _advance(o.mission.id);
    }
  }

  void _checkFlagSteps() {
    var changed = true;
    var guard = 0;
    while (changed && guard++ < 20) {
      changed = false;
      for (final o in objectives()) {
        final f = o.step.flag;
        if (f != null && gs.flags.contains(f)) {
          _advance(o.mission.id);
          changed = true;
          break;
        }
      }
    }
  }

  // ── Effects ──

  void _applyAll(List<Eff> effects) {
    for (final e in effects) {
      _apply(e);
    }
    _checkFlagSteps();
  }

  void _addRes(Resource r, int delta, {bool record = true}) {
    if (r == Resource.hull && delta < 0) {
      final plating = gs.upgrade(Upgrade.hullPlating);
      delta = (delta * (1 - 0.15 * plating)).round();
    }
    final before = gs.res(r);
    gs.setRes(r, before + delta);
    final actual = gs.res(r) - before;
    if (record && actual != 0) _changes.add(Change(r.label, actual, good: actual > 0));
  }

  void _addStat(Stat s, int delta) {
    final before = gs.stat(s);
    gs.setStat(s, before + delta);
    final actual = gs.stat(s) - before;
    if (actual != 0) _changes.add(Change(s.label, actual, good: s == Stat.tension ? actual < 0 : actual > 0));
  }

  /// Being trusted with a task and pulling it off builds trust; failing it
  /// weighs on the person who tried.
  void _performerAftermath(CheckResult check) {
    final c = gs.crewById(check.performerId);
    final def = kCrew[check.performerId];
    if (c == null || def == null || !c.alive) return;
    if (check.passed) {
      _shiftLoyalty(c, 2);
      _changes.add(Change('${def.shortName} trust', 2, good: true));
    } else {
      c.fear = (c.fear + 6).clamp(0, 100);
      _changes.add(Change('${def.shortName} stress', 6, good: false));
    }
  }

  /// Trust above this is hard to raise further and slowly fades without deeds.
  static const highTrust = 75;

  void _shiftLoyalty(CrewMember c, int delta) {
    // Devotion is earned slowly: gains are halved once trust is already high.
    if (delta > 0 && c.loyalty >= highTrust) delta = (delta + 1) ~/ 2;
    if (delta < 0) {
      final q = gs.upgrade(Upgrade.crewQuarters);
      delta = (delta * (1 - 0.2 * q)).round();
      if (delta == 0) delta = -1;
    }
    c.loyalty = (c.loyalty + delta).clamp(0, 100);
  }

  void _gainXp(int amount) {
    final before = gs.rank;
    gs.xp += amount;
    if (gs.rank > before) {
      _notice(NoticeKind.rank, 'Promoted to ${gs.rankTitle}. All checks +2%.');
      gs.addLog(LogKind.story, 'Promoted to ${gs.rankTitle}.');
    }
  }

  void _notice(NoticeKind k, String text) => _notices.add(Notice(k, text));

  void _apply(Eff e) {
    switch (e) {
      case Res(:final res, :final delta):
        _addRes(res, delta);
      case CrewEff(:final who, :final crewId, :final loyalty, :final fear, :final hope, :final trauma):
        final targets = crewId != null
            ? [if (gs.crewAboard(crewId)) gs.crewById(crewId)!]
            : gs.aliveCrew.where((c) {
                final st = kCrew[c.id]?.status;
                return switch (who) {
                  Who.all => true,
                  Who.citizens => st == CrewStatus.citizen,
                  Who.civilians => st == CrewStatus.civilian,
                };
              }).toList();
        if (targets.isEmpty) return;
        for (final c in targets) {
          if (loyalty != 0) _shiftLoyalty(c, loyalty);
          c.fear = (c.fear + fear).clamp(0, 100);
          c.hope = (c.hope + hope).clamp(0, 100);
          c.trauma = (c.trauma + trauma).clamp(0, 100);
        }
        final who_ = crewId != null
            ? crewName(crewId)
            : switch (who) {
                Who.all => 'Crew',
                Who.citizens => 'Citizen crew',
                Who.civilians => 'Civilian crew',
              };
        if (loyalty != 0) _changes.add(Change('$who_ trust', loyalty, good: loyalty > 0));
        if (fear != 0) _changes.add(Change('$who_ stress', fear, good: fear < 0));
        if (hope != 0) _changes.add(Change('$who_ morale', hope, good: hope > 0));
        if (trauma != 0) _changes.add(Change('$who_ trauma', trauma, good: trauma < 0));
      case StatEff(:final stat, :final delta):
        _addStat(stat, delta);
      case Know(:final species, :final delta):
        gs.knowledge[species] = ((gs.knowledge[species] ?? 0) + delta).clamp(0, 100);
        _changes.add(Change('${species.label} knowledge', delta, good: delta > 0));
      case SetFlag(:final flag):
        gs.flags.add(flag);
      case ClearFlag(:final flag):
        gs.flags.remove(flag);
      case AddCounter(:final counter, :final delta):
        gs.counters[counter] = gs.counter(counter) + delta;
        if (counter == 'core') {
          _changes.add(Change('Core fragments decoded', delta, good: true));
          _notice(NoticeKind.discovery, 'Core fragment decoded (${gs.counter('core')} so far).');
        }
      case GiveItem(:final item, :final qty):
        gs.items[item] = gs.itemCount(item) + qty;
        _changes.add(Change('Acquired: ${kItems[item]?.name ?? item}${qty > 1 ? ' ×$qty' : ''}', 0, good: true));
      case TakeItem(:final item, :final qty):
        final left = gs.itemCount(item) - qty;
        if (left <= 0) {
          gs.items.remove(item);
        } else {
          gs.items[item] = left;
        }
        _changes.add(Change('Used: ${kItems[item]?.name ?? item}', 0, good: false));
      case StartMission(:final mission):
        _startMission(mission);
      case FailMission(:final mission):
        final p = gs.missions[mission];
        if (p != null && p.status == MissionStatus.active) {
          p.status = MissionStatus.failed;
          final t = kMissions[mission]?.title ?? mission;
          _changes.add(Change('Mission failed: $t', 0, good: false));
          _notice(NoticeKind.mission, 'Mission failed: $t');
          gs.addLog(LogKind.mission, 'Mission failed: $t.');
        }
      case Discover(:final discovery):
        _discover(discovery);
      case Recruit(:final crewId):
        final def = kCrew[crewId];
        if (def == null || gs.crewById(crewId) != null) return;
        final m = newCrewMember(def);
        if (gs.onDuty(def.preferredDuty) == null) m.duty = def.preferredDuty;
        gs.crew.add(m);
        _changes.add(Change('${def.shortName} joined the crew', 0, good: true));
        _notice(NoticeKind.crew, '${def.name} joined the crew.');
        gs.addLog(LogKind.crew, '${def.name} joined the crew as ${def.role}.');
      case BlockLane(:final a, :final b):
        gs.blockedLanes.add(GameState.laneKey(a, b));
        _changes.add(Change('Route closed: ${kSystemById[a]?.name} – ${kSystemById[b]?.name}', 0, good: false));
      case Reveal(:final system):
        if (gs.revealedExtra.add(system)) {
          _changes.add(Change('Charted: ${kSystemById[system]?.name ?? system}', 0, good: true));
          _notice(NoticeKind.discovery, 'New system charted: ${kSystemById[system]?.name}');
        }
      case DamageSystem(:final system):
        if (gs.damaged.add(system)) {
          _changes.add(Change('${system.label} offline', 0, good: false));
          gs.addLog(LogKind.ship, '${system.label} knocked offline. ${system.damagedEffect}');
        }
      case RepairSystem(:final system):
        final target = system ?? (gs.damaged.isEmpty ? null : gs.damaged.first);
        if (target != null && gs.damaged.remove(target)) {
          _changes.add(Change('${target.label} repaired', 0, good: true));
        }
      case Injure(:final crewId):
        CrewMember? c;
        if (crewId != null) {
          c = gs.crewAboard(crewId) ? gs.crewById(crewId) : null;
        } else {
          final pool = gs.aliveCrew.where((m) => !m.injured).toList();
          if (pool.isNotEmpty) c = pool[gs.nextRandom(pool.length)];
        }
        if (c != null) {
          c.injured = true;
          c.trauma = (c.trauma + 10).clamp(0, 100);
          c.fear = (c.fear + 5).clamp(0, 100);
          _changes.add(Change('${crewName(c.id)} injured', 0, good: false));
          gs.addLog(LogKind.crew, '${kCrew[c.id]?.name} was injured.');
        }
      case Heal():
        for (final c in gs.aliveCrew.where((c) => c.injured)) {
          c.injured = false;
          _changes.add(Change('${crewName(c.id)} treated', 0, good: true));
        }
      case GainXp(:final amount):
        _gainXp(amount);
        _changes.add(Change('XP', amount, good: true));
      case Days(:final delta):
        gs.day += delta;
        _changes.add(Change('Days', delta, good: false));
      case QueueScene(:final scene, :final afterJump):
        if (afterJump) {
          if (!gs.afterJump.contains(scene)) gs.afterJump.add(scene);
        } else {
          _queue(scene);
        }
      case SetChapter(:final chapter):
        if (chapter > gs.chapter) {
          gs.chapter = chapter;
          final ch = kChapters[chapter - 1];
          _notice(NoticeKind.chapter, 'Chapter ${ch.number}: ${ch.title}');
          gs.addLog(LogKind.story, 'Chapter ${ch.number} began: ${ch.title}.');
        }
      case EndGame(:final ending):
        gs.endingId = ending;
    }
  }

  void _discover(String id) {
    final d = kDiscoveries[id];
    if (d == null || !gs.discoveries.add(id)) return;
    _changes.add(Change('Discovery: ${d.name}', 0, good: true));
    _notice(NoticeKind.discovery, 'Discovery logged: ${d.name}');
    gs.addLog(LogKind.discovery, 'Logged ${d.name}.');
    _gainXp(10);
    for (final e in d.rewards) {
      _apply(e);
    }
  }

  // ── Loss conditions ──

  /// Average crew trust below which the crew takes the ship on the next jump.
  static const mutinyTrust = 30;

  /// Average crew trust below which every jump report warns of mutiny.
  static const mutinyWarnTrust = 40;

  /// True when jumping now would end the game in mutiny.
  bool get mutinyImminent => gs.aliveCrew.isNotEmpty && gs.avgLoyalty < mutinyTrust;

  void _checkLoss({required bool afterJump}) {
    if (gs.isOver) return;
    if (gs.res(Resource.hull) <= 0) {
      _end('lost_ship', 'The hull failed.');
      return;
    }
    // Mutiny happens on a jump, never mid-conversation: a decision that breaks
    // trust leaves one chance to talk the crew round before leaving.
    final trust = gs.avgLoyalty.round();
    final crewed = gs.aliveCrew.isNotEmpty;
    if (afterJump && crewed && gs.avgLoyalty < mutinyTrust) {
      _end('mutiny', 'Crew trust collapsed.');
      return;
    }
    if (crewed && gs.avgLoyalty < mutinyTrust) {
      if (gs.flags.add('mutiny_brewing')) {
        _notice(NoticeKind.warning,
            'MUTINY BREWING: average crew trust is $trust. If it is still below $mutinyTrust when you next jump, the crew will take the ship. Talk to them first.');
      }
    } else {
      gs.flags.remove('mutiny_brewing');
      if (afterJump && crewed && gs.avgLoyalty < mutinyWarnTrust) {
        _notice(NoticeKind.warning, 'Mutiny risk: average crew trust is $trust. Below $mutinyTrust, the crew will take the ship on the next jump.');
      }
    }
    if (afterJump) {
      final critical = gs.res(Resource.oxygen) <= 0 || gs.res(Resource.rations) <= 0;
      if (critical) {
        gs.criticalStreak += 1;
        // Limping into a trade post always buys one last chance to resupply.
        if (gs.criticalStreak >= 3 && !here.trade) {
          _end('stranded', 'Life support and supplies ran out.');
          return;
        }
        _notice(NoticeKind.warning,
            gs.criticalStreak >= 2
                ? 'CRITICAL: ${gs.res(Resource.oxygen) <= 0 ? 'life support' : 'rations'} exhausted. The crew will not survive another jump without resupply.'
                : 'CRITICAL: ${gs.res(Resource.oxygen) <= 0 ? 'life support' : 'rations'} exhausted. Resupply within 2 jumps or the crew will not survive.');
      } else {
        gs.criticalStreak = 0;
      }
    }
  }

  void _end(String endingId, String reason) {
    gs.endingId = endingId;
    gs.lossReason = reason;
    gs.addLog(LogKind.warning, reason);
  }

  bool get isVictory => gs.endingId != null && storyEndings.contains(gs.endingId);

  // ── Ship actions ──

  /// Scan the current system once. Requires working sensors.
  ActionResult scan() {
    if (gs.scanned.contains(gs.location)) return const ActionResult.fail('This system has already been scanned.');
    if (gs.damaged.contains(ShipSystem.sensors)) return const ActionResult.fail('Sensors are offline. Repair them first.');
    if (gs.pendingScenes.isNotEmpty) return const ActionResult.fail('Resolve the current situation first.');
    _begin();
    final sys = here;
    gs.scanned.add(sys.id);
    if (sys.scanDiscovery != null) _discover(sys.scanDiscovery!);
    _applyAll(sys.scanEffects);
    final sci = gs.onDuty(Duty.science);
    if (sci != null && !sci.injured) _addStat(Stat.insight, 3);
    if (gs.upgrade(Upgrade.sensorSuite) > 0) _addRes(Resource.credits, 10 * gs.upgrade(Upgrade.sensorSuite));
    if (gs.hasItem('field_scanner')) _addRes(Resource.salvage, 10);
    if (sys.scanScene != null && !gs.seenScenes.contains(sys.scanScene)) _queue(sys.scanScene!);
    gs.counters['scans'] = gs.counter('scans') + 1;
    if (gs.counter('scans') >= 5) gs.flags.add('survey_done');
    _checkFlagSteps();
    return ActionResult(text: kDiscoveries[sys.scanDiscovery]?.text, changes: _takeChanges(), notices: _takeNotices());
  }

  bool get canScan => !gs.scanned.contains(gs.location) && !gs.damaged.contains(ShipSystem.sensors);

  TalkResult talk(String crewId) {
    final c = gs.crewById(crewId);
    final def = kCrew[crewId];
    if (c == null || def == null || !c.alive) throw ArgumentError('No such crew member aboard');
    _begin();
    String line;
    final chKey = 'talk_ch${gs.chapter}';
    final chLine = def.chapterTalk.length >= gs.chapter ? def.chapterTalk[gs.chapter - 1] : '';
    if (chLine.isNotEmpty && !c.memories.contains(chKey)) {
      line = chLine;
      c.memories.add(chKey);
    } else {
      final tier = c.loyalty >= 80
          ? 0
          : c.loyalty >= 60
              ? 1
              : c.loyalty >= 40
                  ? 2
                  : 3;
      line = def.talk[tier];
    }
    final counted = c.lastTalkDay != gs.day;
    if (counted) {
      c.lastTalkDay = gs.day;
      // Conversation repairs trust; only deeds build devotion.
      final gain = talkTrustGain(c.loyalty);
      _shiftLoyalty(c, gain);
      c.fear = (c.fear - 3).clamp(0, 100);
      c.hope = (c.hope + 2).clamp(0, 100);
      if (gain > 0) _changes.add(Change('${def.shortName} trust', gain, good: true));
      _changes.add(Change('${def.shortName} stress', -3, good: true));
      if (gs.stat(Stat.tension) > 0) _addStat(Stat.tension, -1);
    }
    gs.flags.add('talked_crew');
    _checkFlagSteps();
    return TalkResult(render(line), counted, changes: _takeChanges(), notices: _takeNotices());
  }

  /// Trust gained from a conversation, by current trust.
  static int talkTrustGain(int loyalty) => loyalty < 50 ? 3 : loyalty < 65 ? 2 : loyalty < 75 ? 1 : 0;

  bool canTalk(String crewId) => gs.crewById(crewId)?.lastTalkDay != gs.day;

  void assignDuty(String crewId, Duty? duty) {
    final c = gs.crewById(crewId);
    if (c == null || !c.alive) return;
    if (duty != null) {
      final holder = gs.onDuty(duty);
      if (holder != null && holder != c) holder.duty = null;
    }
    c.duty = duty;
  }

  // ── Trade, shipyard and items ──

  bool get canTrade => here.trade;
  bool get hasShipyard => here.shipyard;

  int price(int base) {
    var p = base.toDouble();
    if (gs.location == 'relay' && gs.flags.contains('pol_friend')) p *= 0.8;
    if (gs.location == 'wreckfield' && gs.flags.contains('moxen_hostile')) p *= 1.5;
    return p.round();
  }

  int get salvageRate => gs.location == 'wreckfield' && !gs.flags.contains('moxen_hostile') ? 2 : 1;

  ActionResult buy(String wareId) {
    if (!canTrade) return const ActionResult.fail('There is no trade post here.');
    final w = kWares.where((w) => w.id == wareId).firstOrNull;
    if (w == null) return const ActionResult.fail('Unknown item.');
    final cost = price(w.price);
    if (gs.res(Resource.credits) < cost) return ActionResult.fail('You need ₢$cost.');
    _begin();
    _addRes(Resource.credits, -cost);
    _applyAll(w.effects);
    return ActionResult(text: 'Purchased ${w.name}.', changes: _takeChanges(), notices: _takeNotices());
  }

  ActionResult sellSalvage() {
    if (!canTrade) return const ActionResult.fail('There is no trade post here.');
    final s = gs.res(Resource.salvage);
    if (s == 0) return const ActionResult.fail('No salvage to sell.');
    _begin();
    _addRes(Resource.salvage, -s);
    _addRes(Resource.credits, s * salvageRate);
    return ActionResult(text: 'Sold $s salvage.', changes: _takeChanges());
  }

  int get repairCost => gs.damaged.length * 15 + ((100 - gs.res(Resource.hull)) + 1) ~/ 2;

  ActionResult repairShip() {
    if (!hasShipyard) return const ActionResult.fail('There is no shipyard here.');
    if (!const NeedsRepair().test(gs)) return const ActionResult.fail('The ship needs no repairs.');
    _begin();
    var credits = gs.res(Resource.credits);
    for (final s in List.of(gs.damaged)) {
      if (credits < 15) break;
      credits -= 15;
      gs.damaged.remove(s);
      _changes.add(Change('${s.label} repaired', 0, good: true));
    }
    final hullMissing = 100 - gs.res(Resource.hull);
    final hullGain = (credits * 2).clamp(0, hullMissing);
    credits -= (hullGain + 1) ~/ 2;
    final spent = gs.res(Resource.credits) - credits;
    if (spent == 0) return const ActionResult.fail('You cannot afford any repairs.');
    _addRes(Resource.credits, -spent);
    _addRes(Resource.hull, hullGain);
    return ActionResult(text: 'Shipyard repairs complete.', changes: _takeChanges());
  }

  static const maxUpgradeLevel = 3;

  ActionResult buyUpgrade(Upgrade u) {
    if (!hasShipyard) return const ActionResult.fail('There is no shipyard here.');
    final lvl = gs.upgrade(u);
    if (lvl >= maxUpgradeLevel) return const ActionResult.fail('Already at maximum level.');
    final cost = price(UpgradeInfo.cost(lvl));
    if (gs.res(Resource.credits) < cost) return ActionResult.fail('You need ₢$cost.');
    _begin();
    _addRes(Resource.credits, -cost);
    gs.upgrades[u] = lvl + 1;
    _changes.add(Change('${u.label} Mk.${lvl + 1}', 0, good: true));
    gs.addLog(LogKind.ship, 'Installed ${u.label} Mk.${lvl + 1}.');
    return ActionResult(text: '${u.label} upgraded to Mk.${lvl + 1}.', changes: _takeChanges());
  }

  String? itemBlock(String itemId) {
    final it = kItems[itemId];
    if (it == null || !gs.hasItem(itemId)) return 'You do not have that item.';
    if (!it.usable) return 'This item works passively.';
    if (it.usableIf != null && !it.usableIf!.test(gs)) return it.usableIf!.reason;
    return null;
  }

  ActionResult useItem(String itemId) {
    final block = itemBlock(itemId);
    if (block != null) return ActionResult.fail(block);
    final it = kItems[itemId]!;
    _begin();
    _applyAll(it.onUse);
    if (it.consumable) {
      final left = gs.itemCount(itemId) - 1;
      if (left <= 0) {
        gs.items.remove(itemId);
      } else {
        gs.items[itemId] = left;
      }
    }
    gs.addLog(LogKind.ship, 'Used ${it.name}.');
    return ActionResult(text: 'Used ${it.name}.', changes: _takeChanges(), notices: _takeNotices());
  }

  int get fieldRepairCost {
    final eng = gs.onDuty(Duty.engineering);
    return eng != null && !eng.injured ? 8 : 15;
  }

  String? get fieldRepairBlock {
    if (!const NeedsRepair().test(gs)) return 'Nothing needs repair.';
    if (gs.res(Resource.salvage) < fieldRepairCost) return 'Needs $fieldRepairCost salvage.';
    return null;
  }

  /// Patch the ship with salvage. Takes a day.
  ActionResult fieldRepair() {
    final block = fieldRepairBlock;
    if (block != null) return ActionResult.fail(block);
    _begin();
    _addRes(Resource.salvage, -fieldRepairCost);
    if (gs.damaged.isNotEmpty) {
      _apply(const RepairSystem());
    } else {
      _addRes(Resource.hull, 12);
    }
    gs.day += 1;
    _changes.add(const Change('Days', 1, good: false));
    return ActionResult(text: 'Field repairs complete.', changes: _takeChanges());
  }

  bool get needsBeacon => !gs.isOver && gs.res(Resource.fuel) < jumpCost;

  /// Fallback when out of fuel: an Accord tender arrives, slowly, and not for free.
  ActionResult emergencyBeacon() {
    if (!needsBeacon) return const ActionResult.fail('You have enough fuel to jump.');
    _begin();
    _addRes(Resource.fuel, 15);
    _addRes(Resource.rations, 10);
    _addRes(Resource.oxygen, 10);
    gs.day += 2;
    _changes.add(const Change('Days', 2, good: false));
    _addStat(Stat.reputation, -5);
    gs.addLog(LogKind.warning, 'Emergency beacon: an Accord tender transferred fuel and emergency supplies.');
    _checkLoss(afterJump: false);
    return ActionResult(
      text: 'Two days later, an Accord tender transfers enough fuel and supplies to get you moving. The paperwork will follow you.',
      changes: _takeChanges(),
      notices: _takeNotices(),
    );
  }

  // ── Narrative summaries ──

  /// "Previously on…" recap for Continue and the journal.
  List<String> recap() {
    final ch = kChapters[gs.chapter - 1];
    final out = <String>['Chapter ${ch.number}: ${ch.title}', ch.recap];
    final recent = gs.decisions.reversed.take(3).toList().reversed;
    for (final d in recent) {
      out.add('Day ${d.day}: ${d.summary}');
    }
    final obj = mainObjective;
    if (obj != null) out.add('Current objective: ${obj.step.objective}');
    return out;
  }

  EndingReport endingReport() {
    final id = gs.endingId ?? 'stranded';
    final ending = kEndings[id]!;
    final lines = <EpilogueLine>[];
    if (storyEndings.contains(id)) {
      for (final c in gs.aliveCrew) {
        String? text;
        for (final f in kEpilogueFlagOverrides.entries) {
          if (gs.flags.contains(f.key) && f.value.containsKey(c.id)) text = f.value[c.id];
        }
        text ??= c.loyalty < 50 ? kEpilogueLowTrust[c.id] : kEpilogues[c.id]?[id];
        if (text != null) lines.add(EpilogueLine(c.id, kCrew[c.id]!.name, text));
      }
    }
    final done = gs.missions.values.where((m) => m.status == MissionStatus.completed).length;
    return EndingReport(ending, storyEndings.contains(id), lines, {
      'Days in service': '${gs.day}',
      'Jumps': '${gs.jumps}',
      'Decisions': '${gs.decisions.length}',
      'Missions completed': '$done',
      'Discoveries': '${gs.discoveries.length} / ${kDiscoveryDefs.length}',
      'Core fragments': '${gs.counter('core')}',
      'Final rank': gs.rankTitle,
    });
  }
}
