// Plays complete campaigns with scripted "players" to prove the game can always
// be finished (no soft-locks), that every story ending is reachable, and to
// collect balance numbers. Run with: flutter test test/campaign_sim_test.dart

import 'dart:collection';

import 'package:flutter_test/flutter_test.dart';
import 'package:starship_frontier/content/codex.dart';
import 'package:starship_frontier/content/galaxy.dart';
import 'package:starship_frontier/content/story.dart';
import 'package:starship_frontier/core/engine.dart';
import 'package:starship_frontier/core/model.dart';
import 'package:starship_frontier/core/rules.dart';

enum Style { random, obedient, truthSeeker, crewFirst, harsh }

class Bot {
  final GameEngine e;
  final Style style;
  final int seed;
  int _r;
  Bot(this.e, this.style, this.seed) : _r = seed * 7919 + 13;

  int rand(int n) {
    _r = (_r * 1103515245 + 12345) & 0x7fffffff;
    return _r % n;
  }

  GameState get gs => e.gs;

  /// Final-scene preferences that define each play style.
  static const finale = {
    Style.obedient: 'deliver',
    Style.truthSeeker: 'broadcast',
    Style.crewFirst: 'refuse',
    Style.harsh: 'deliver',
  };

  static const liked = {
    Style.obedient: {Approach.command, Approach.tactical},
    Style.truthSeeker: {Approach.scientific, Approach.diplomatic},
    Style.crewFirst: {Approach.crew, Approach.moral},
    Style.harsh: {Approach.command, Approach.tactical},
  };

  String pickOption(Scene s) {
    final views = e.optionsFor(s).where((v) => !v.locked).toList();
    if (style == Style.random) return views[rand(views.length)].option.id;
    final want = finale[style];
    final fin = views.where((v) => v.option.id == want);
    if (s.id == 's_vale' && fin.isNotEmpty) return want!;
    if (s.id == 's_distress' || s.id == 's_solune' || s.id == 's_cress') {
      // Avoid the "walk away" options a real player rarely picks first.
      final keep = views.where((v) => !{'leave', 'refuse'}.contains(v.option.id)).toList();
      if (keep.isNotEmpty) return keep[rand(keep.length)].option.id;
    }
    int score(OptionView v) {
      var sc = rand(20);
      if (liked[style]!.contains(v.option.approach)) sc += 25;
      if (v.odds != null) sc += (v.odds!.chance - 50) ~/ 2;
      return sc;
    }

    views.sort((a, b) => score(b) - score(a));
    return views.first.option.id;
  }

  List<String> neighbours(String id) => [
        for (final l in kSystemById[id]!.lanes)
          if (e.isRevealed(l) && !e.laneBlocked(id, l) && (l != 'accordprime' || kAccordPrimeGate.test(gs))) l,
      ];

  /// Next hop on the shortest route to any of [targets], or null.
  String? routeTo(Iterable<String> targets) {
    final goal = targets.toSet();
    if (goal.isEmpty) return null;
    final prev = <String, String>{};
    final q = Queue<String>()..add(gs.location);
    final seen = {gs.location};
    while (q.isNotEmpty) {
      final cur = q.removeFirst();
      if (goal.contains(cur) && cur != gs.location) {
        var step = cur;
        while (prev[step] != gs.location) {
          step = prev[step]!;
        }
        return step;
      }
      for (final n in neighbours(cur)) {
        if (seen.add(n)) {
          prev[n] = cur;
          q.add(n);
        }
      }
    }
    return null;
  }

  final mins = <String, int>{};
  final trustAtChapter = <int, int>{};
  final jumpsAtChapter = <int, int>{};
  void track() {
    trustAtChapter.putIfAbsent(gs.chapter, () => gs.avgLoyalty.round());
    jumpsAtChapter.putIfAbsent(gs.chapter, () => gs.jumps);
    void m(String k, int v) => mins[k] = (mins[k] == null || v < mins[k]!) ? v : mins[k]!;
    m('fuel', gs.res(Resource.fuel));
    m('rations', gs.res(Resource.rations));
    m('oxygen', gs.res(Resource.oxygen));
    m('hull', gs.res(Resource.hull));
    m('trust', gs.avgLoyalty.round());
  }

  void maintain() {
    // The careless player only shops when forced and never talks to the crew.
    if (style == Style.random) {
      for (final m in e.offers) {
        if (rand(2) == 0) e.acceptMission(m.id);
      }
      // ...but does follow the objective tracker.
      if (e.objectives().any((o) => o.step.flag == 'talked_crew')) e.talk(gs.aliveCrew.first.id);
      if (e.canTrade && gs.res(Resource.fuel) < 15) e.buy('fuel');
      if (e.canTrade && gs.res(Resource.rations) < 10) e.buy('rations');
      if (e.canTrade && gs.res(Resource.oxygen) < 10) e.buy('oxygen');
      return;
    }
    if (e.canTrade) {
      if (gs.res(Resource.salvage) > 0) e.sellSalvage();
      for (final (ware, res, low) in [
        ('fuel', Resource.fuel, 45),
        ('rations', Resource.rations, 40),
        ('oxygen', Resource.oxygen, 40),
      ]) {
        var guard = 0;
        while (gs.res(res) < low && guard++ < 3 && e.buy(ware).ok) {}
      }
    }
    if (e.hasShipyard && (gs.res(Resource.hull) < 70 || gs.damaged.isNotEmpty)) e.repairShip();
    if (e.hasShipyard && gs.res(Resource.credits) > 140) {
      for (final u in [Upgrade.driveCore, Upgrade.hullPlating, Upgrade.crewQuarters]) {
        if (gs.upgrade(u) < 2) {
          e.buyUpgrade(u);
          break;
        }
      }
    }
    for (final id in gs.items.keys.toList()) {
      if (kItems[id]!.usable && e.itemBlock(id) == null && (id != 'repair_kit' || gs.damaged.isNotEmpty || gs.res(Resource.hull) < 60)) {
        e.useItem(id);
      }
    }
    if (e.fieldRepairBlock == null && gs.damaged.isNotEmpty) e.fieldRepair();
    // Talk to the least trusting crew member each day (the harsh commander
    // never does, so mutiny must be reachable for that style).
    if (style == Style.harsh) {
      for (final m in e.offers) {
        e.acceptMission(m.id);
      }
      if (e.objectives().any((o) => o.step.flag == 'talked_crew')) e.talk(gs.aliveCrew.first.id);
      if (e.canScan && gs.pendingScenes.isEmpty) e.scan();
      return;
    }
    final crew = gs.aliveCrew..sort((a, b) => a.loyalty - b.loyalty);
    for (final c in crew) {
      if (e.canTalk(c.id)) {
        e.talk(c.id);
        break;
      }
    }
    for (final m in e.offers) {
      if (style != Style.random || rand(2) == 0) e.acceptMission(m.id);
    }
    if (e.canScan && gs.pendingScenes.isEmpty) e.scan();
  }

  /// Plays until the game ends. Returns false on a soft-lock.
  bool play({int maxActions = 800}) {
    var actions = 0;
    var idleAtTarget = 0;
    while (!gs.isOver) {
      if (++actions > maxActions) return false;
      track();
      e.takeHails();
      final s = e.currentScene;
      if (s != null) {
        e.resolve(pickOption(s));
        continue;
      }
      maintain();
      if (e.currentScene != null) continue;
      if (e.needsBeacon) {
        if (e.canTrade && e.buy('fuel').ok) continue;
        e.emergencyBeacon();
        continue;
      }
      final objs = e.objectives();
      final targets = <String>[
        for (final o in objs.where((o) => o.mission.type == MissionType.main)) ...o.step.at,
      ];
      final side = <String>[
        for (final o in objs.where((o) => o.mission.type != MissionType.main)) ...o.step.at,
      ];
      String? next;
      if (targets.contains(gs.location)) {
        // At the objective but nothing happened: replay an available encounter.
        final enc = e.localEncounters;
        if (enc.isNotEmpty && idleAtTarget++ < 2) {
          e.meet(enc.first.id);
          continue;
        }
      }
      idleAtTarget = 0;
      if (style != Style.random && side.isNotEmpty && rand(3) == 0) next = routeTo(side);
      next ??= routeTo(targets.where((t) => t != gs.location));
      if (next == null || rand(10) == 0) {
        final n = neighbours(gs.location);
        next = n[rand(n.length)];
      }
      if (e.travelBlock(next) != null) {
        if (e.needsBeacon) e.emergencyBeacon();
        continue;
      }
      e.travel(next);
    }
    return true;
  }
}

void main() {
  test('bots can always finish the campaign and reach every story ending', () {
    final endings = <String, int>{};
    final byStyle = <Style, Map<String, int>>{};
    final days = <int>[];
    final jumps = <int>[];
    final lossChapters = <int>[];
    final missionsDone = <int>[];
    var softLocks = 0;
    final minStats = <String, List<int>>{};
    final trust = <String, List<int>>{}; // style.metric -> values
    final randomSeen = {for (final sc in kRandomPool) sc.id: 0};
    const runsPerStyle = 150;
    for (final style in Style.values) {
      for (var i = 0; i < runsPerStyle; i++) {
        final bg = Background.values[i % Background.values.length];
        final dep = Departure.values[(i ~/ 4) % Departure.values.length];
        final gs = GameEngine.newGame(name: 'Bot', background: bg, departure: dep, seed: i * 31 + style.index);
        final bot = Bot(GameEngine(gs), style, i);
        final ok = bot.play();
        if (!ok) {
          softLocks++;
          // ignore: avoid_print
          print('SOFTLOCK style=$style seed=$i ch=${gs.chapter} at=${gs.location} '
              'obj=${bot.e.objectives().map((o) => '${o.mission.id}#${o.stepIndex}')} '
              'fuel=${gs.res(Resource.fuel)} pending=${gs.pendingScenes}');
          continue;
        }
        void t(String k, int v) => (trust['${style.name}.$k'] ??= []).add(v);
        if (bot.trustAtChapter[3] != null) t('ch3', bot.trustAtChapter[3]!);
        if (bot.trustAtChapter[5] != null) t('ch5', bot.trustAtChapter[5]!);
        t('end', gs.avgLoyalty.round());
        if (bot.jumpsAtChapter[5] != null && GameEngine.storyEndings.contains(gs.endingId)) t('ch5Jumps', gs.jumps - bot.jumpsAtChapter[5]!);
        for (final id in randomSeen.keys) {
          if (gs.seenScenes.contains(id)) randomSeen[id] = randomSeen[id]! + 1;
        }
        t('lowTrustCrew', gs.aliveCrew.where((c) => c.loyalty < 50).length);
        t('devotedCrew', gs.aliveCrew.where((c) => c.loyalty >= GameEngine.devotedTrust).length);
        for (final k in bot.mins.keys) {
          (minStats['${style.name}.$k'] ??= []).add(bot.mins[k]!);
        }
        final end = gs.endingId!;
        endings[end] = (endings[end] ?? 0) + 1;
        (byStyle[style] ??= {})[end] = (byStyle[style]![end] ?? 0) + 1;
        if (GameEngine.storyEndings.contains(end)) {
          days.add(gs.day);
          jumps.add(gs.jumps);
        } else {
          lossChapters.add(gs.chapter);
          // ignore: avoid_print
          print('LOSS $end style=${style.name} dep=${dep.name} ch=${gs.chapter} at=${gs.location} day=${gs.day} '
              'fuel=${gs.res(Resource.fuel)} rat=${gs.res(Resource.rations)} o2=${gs.res(Resource.oxygen)} cr=${gs.res(Resource.credits)} '
              'crew=${gs.aliveCrew.length} last=${gs.log.reversed.take(4).map((l) => l.text).toList()}');
        }
        missionsDone.add(gs.missions.values.where((m) => m.status == MissionStatus.completed).length);
      }
    }
    double avg(List<int> l) => l.isEmpty ? 0 : l.reduce((a, b) => a + b) / l.length;
    // ignore: avoid_print
    print('Endings: $endings');
    for (final e in byStyle.entries) {
      // ignore: avoid_print
      print('  ${e.key.name}: ${e.value}');
    }
    // ignore: avoid_print
    print('Wins: avg ${avg(days).toStringAsFixed(1)} days, ${avg(jumps).toStringAsFixed(1)} jumps. '
        'Losses by chapter: ${{for (final c in lossChapters.toSet()) c: lossChapters.where((x) => x == c).length}}. '
        'Missions completed avg ${avg(missionsDone).toStringAsFixed(1)}. Soft-locks: $softLocks');

    for (final k in minStats.keys) {
      final l = minStats[k]!..sort();
      // ignore: avoid_print
      print('  min $k: p10=${l[l.length ~/ 10]} median=${l[l.length ~/ 2]}');
    }
    for (final k in trust.keys) {
      // ignore: avoid_print
      print('  trust $k: avg ${avg(trust[k]!).toStringAsFixed(1)}');
    }
    // ignore: avoid_print
    print('Random events seen (runs): $randomSeen');
    expect(softLocks, 0);
    for (final e in randomSeen.entries) {
      expect(e.value, greaterThan(0), reason: 'random event ${e.key} never fired');
    }
    for (final e in GameEngine.storyEndings) {
      expect(endings[e] ?? 0, greaterThan(0), reason: 'ending $e never reached');
    }
    expect(endings['mutiny'] ?? 0, greaterThan(0), reason: 'a harsh commander should be able to lose the crew');
  });
}
