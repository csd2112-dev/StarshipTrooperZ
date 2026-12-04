// QA tool: plays the real engine to a given chapter and prints the save JSON.
//
//   dart run tool/make_save.dart <chapter 1-5> [seed] [--end] [--scene <scene id>]
//
// --scene replaces whatever is pending with the given scene, to inspect it.
//
// Used to load mid-campaign states into the browser build for visual testing.

import 'dart:convert';
import 'dart:io';

import 'package:starship_frontier/content/galaxy.dart';
import 'package:starship_frontier/core/engine.dart';
import 'package:starship_frontier/core/model.dart';
import 'package:starship_frontier/core/rules.dart';

void main(List<String> args) {
  final target = args.isEmpty ? 3 : int.parse(args[0]);
  final seed = args.length > 1 && !args[1].startsWith('--') ? int.parse(args[1]) : 5;
  final toEnd = args.contains('--end');
  final sceneAt = args.indexOf('--scene');
  final forceScene = sceneAt >= 0 && sceneAt + 1 < args.length ? args[sceneAt + 1] : null;
  final e = GameEngine(GameEngine.newGame(
    name: 'Rook',
    background: Background.xenodataAnalyst,
    departure: Departure.vektaraStation,
    seed: seed,
  ));
  final gs = e.gs;
  var guard = 0;
  while (!gs.isOver && guard++ < 600) {
    e.takeHails();
    final s = e.currentScene;
    if (s != null) {
      if (!toEnd && gs.chapter >= target) break;
      final views = e.optionsFor(s).where((v) => !v.locked).toList();
      views.sort((a, b) => (b.odds?.chance ?? 60) - (a.odds?.chance ?? 60));
      final pick = s.id == 's_vale' ? views.firstWhere((v) => v.option.id == 'broadcast', orElse: () => views.first) : views.first;
      e.resolve(pick.option.id);
      continue;
    }
    if (!toEnd && gs.chapter >= target) break;
    if (e.canTrade) {
      if (gs.res(Resource.fuel) < 50) e.buy('fuel');
      if (gs.res(Resource.rations) < 45) e.buy('rations');
      if (gs.res(Resource.oxygen) < 45) e.buy('oxygen');
    }
    for (final c in gs.aliveCrew) {
      if (e.canTalk(c.id)) {
        e.talk(c.id);
        break;
      }
    }
    if (e.canScan) e.scan();
    for (final m in e.offers) {
      e.acceptMission(m.id);
    }
    if (e.currentScene != null) continue;
    if (e.needsBeacon) {
      e.emergencyBeacon();
      continue;
    }
    final at = gs.location;
    final targets = [for (final o in e.objectives().where((o) => o.mission.type == MissionType.main)) ...o.step.at];
    if (targets.contains(at) && e.localEncounters.isNotEmpty) {
      e.meet(e.localEncounters.first.id);
      continue;
    }
    List<String>? best;
    for (final t in targets.where((t) => t != at)) {
      final r = e.route(t);
      if (r != null && (best == null || r.length < best.length)) best = r;
    }
    final next = best?.first ?? kSystemById[at]!.lanes.firstWhere((l) => e.travelBlock(l) == null);
    e.travel(next);
  }
  e.takeHails();
  if (forceScene != null) {
    gs.pendingScenes
      ..clear()
      ..add(forceScene);
  }
  stdout.write(jsonEncode(gs.toJson()));
}
