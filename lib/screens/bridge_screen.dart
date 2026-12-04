// The bridge: the main game screen. Map in the centre, objective tracker on
// the left, location and jump planner on the right, crew along the bottom.
// Story overlays (jump report → hails → outcome → decision) sit on top.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/game_controller.dart';
import '../content/crew.dart';
import '../content/galaxy.dart';
import '../core/engine.dart';
import '../core/model.dart';
import '../core/rules.dart';
import '../services/audio_service.dart';
import '../ui/crew_panel.dart';
import '../ui/journal_panel.dart';
import '../ui/scene_view.dart';
import '../ui/ship_panel.dart';
import '../ui/star_map.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

class BridgeScreen extends StatefulWidget {
  const BridgeScreen({super.key});

  @override
  State<BridgeScreen> createState() => _BridgeScreenState();
}

class _BridgeScreenState extends State<BridgeScreen> {
  TravelReport? _report;
  List<DialogueLine> _hails = [];
  Resolution? _result;
  bool _hailsChecked = false;

  /// Holds keyboard focus for the bridge shortcuts (J, C, S, T, Esc).
  final _focus = FocusNode(debugLabel: 'bridge');

  GameController get ctl => GameScope.read(context);

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_hailsChecked) {
      _hailsChecked = true;
      _hails = ctl.takeHails();
    }
  }

  /// The scene shown last build, to spot a newly arrived one.
  String? _lastSceneKey;

  bool get _overlayOpen =>
      ctl.pendingRecap || _report != null || _hails.isNotEmpty || _result != null || ctl.engine.currentScene != null;

  void _jump(String dest) {
    final r = ctl.travel(dest);
    setState(() => _report = r);
  }

  void _afterOverlay() {
    if (!_overlayOpen) ctl.showEndingIfOver();
  }

  void _open(Widget panel) => showPanel(context, (_) => panel);

  @override
  Widget build(BuildContext context) {
    final ctl = GameScope.of(context);
    final e = ctl.engine;
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= 1180;

    // A story scene that arrives while a panel is open closes the panel, so it
    // is never hidden. Only on arrival: menus opened from the scene itself
    // (such as the performer picker) must stay open.
    final sceneKey = e.currentScene == null ? null : '${e.currentScene!.id}#${ctl.gs.decisions.length}';
    if (sceneKey != null && sceneKey != _lastSceneKey && !(ModalRoute.of(context)?.isCurrent ?? true)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
      });
    }
    _lastSceneKey = sceneKey;

    Widget? overlay;
    if (ctl.pendingRecap) {
      overlay = RecapView(
        lines: e.recap(),
        onContinue: () {
          ctl.pendingRecap = false;
          ctl.touch();
        },
      );
    } else if (_report != null) {
      overlay = TravelReportView(
        report: _report!,
        onContinue: () {
          setState(() {
            _report = null;
            _hails = ctl.takeHails();
          });
          _afterOverlay();
        },
      );
    } else if (_hails.isNotEmpty) {
      overlay = HailView(
        lines: _hails,
        onContinue: () {
          setState(() => _hails = []);
          _afterOverlay();
        },
      );
    } else if (_result != null) {
      overlay = ResultView(
        result: _result!,
        onContinue: () {
          setState(() => _result = null);
          _afterOverlay();
        },
      );
    } else if (e.currentScene != null && !ctl.gs.isOver) {
      final scene = e.currentScene!;
      overlay = SceneView(
        key: ValueKey('scene-${scene.id}-${ctl.gs.decisions.length}'),
        scene: scene,
        onChoose: (id, performer) => setState(() => _result = ctl.resolve(id, performer: performer)),
      );
    }

    if (overlay == null) {
      // An overlay that just closed took its focus with it: take it back so
      // the bridge shortcuts keep working.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_focus.hasFocus && (ModalRoute.of(context)?.isCurrent ?? false)) _focus.requestFocus();
      });
    }

    final body = Column(children: [
      _TopBar(
        onJournal: () => _open(const JournalPanel()),
        onCrew: () => _open(const CrewPanel()),
        onShip: () => _open(const ShipPanel()),
        onSettings: () => _open(const SettingsPanel(inGame: true)),
      ),
      Expanded(
        child: wide
            ? Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                SizedBox(width: 300, child: _LeftColumn(onOpenMissions: () => _open(const JournalPanel(initialTab: 1)))),
                const Expanded(child: _MapArea()),
                SizedBox(width: 340, child: _RightColumn(onJump: _jump, open: _open)),
              ])
            : Column(children: [
                _CompactObjective(onOpen: () => _open(const JournalPanel(initialTab: 1))),
                const Expanded(child: _MapArea()),
                SizedBox(height: 250, child: _RightColumn(onJump: _jump, open: _open, compact: true)),
              ]),
      ),
      _CrewStrip(onOpen: (id) => _open(CrewPanel(initial: id))),
    ]);

    return CallbackShortcuts(
      bindings: _overlayOpen
          ? const {}
          : {
              const SingleActivator(LogicalKeyboardKey.keyJ): () => _open(const JournalPanel()),
              const SingleActivator(LogicalKeyboardKey.keyC): () => _open(const CrewPanel()),
              const SingleActivator(LogicalKeyboardKey.keyS): () => _open(const ShipPanel()),
              const SingleActivator(LogicalKeyboardKey.keyT): () {
                if (e.canTrade || e.hasShipyard) _open(const TradePanel());
              },
              const SingleActivator(LogicalKeyboardKey.escape): () => ctl.select(null),
            },
      child: Focus(
        focusNode: _focus,
        autofocus: true,
        child: Scaffold(
          body: Stack(children: [
            Positioned.fill(child: Starfield(animate: !ctl.settings.reduceMotion)),
            Positioned.fill(child: body),
            if (overlay != null) Positioned.fill(child: overlay),
            if (overlay == null && !ctl.settings.tutorialDone) const Positioned(left: 0, right: 0, bottom: 110, child: Center(child: _Tutorial())),
            // Toasts sit over the map's top-right corner, clear of the side panels.
            Positioned(top: wide ? 96 : 120, right: wide ? 356 : Space.l, child: const _ToastLayer()),
          ]),
        ),
      ),
    );
  }
}

// ─── Top bar ─────────────────────────────────────────────────────────────────

class _TopBar extends StatelessWidget {
  final VoidCallback onJournal, onCrew, onShip, onSettings;
  const _TopBar({required this.onJournal, required this.onCrew, required this.onShip, required this.onSettings});

  @override
  Widget build(BuildContext context) {
    final ctl = GameScope.of(context);
    final gs = ctl.gs;
    final e = ctl.engine;
    final ch = gs.chapter;
    final narrow = MediaQuery.sizeOf(context).width < 900;
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: Space.l),
      decoration: BoxDecoration(color: C.bgRaised.withAlpha(240), border: const Border(bottom: BorderSide(color: C.border))),
      child: Row(children: [
        if (!narrow)
          Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('ACV MERIDIAN', style: T.h3.copyWith(fontSize: 17, letterSpacing: 2)),
            Text('Chapter $ch · Day ${gs.day}', style: T.bodyS.copyWith(fontSize: 12)),
          ]),
        if (!narrow) const SizedBox(width: Space.xl),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              _Gauge(Icons.shield_outlined, 'Hull', gs.res(Resource.hull), 'Hull integrity. The ship is lost at 0.'),
              _Gauge(Icons.local_gas_station_outlined, 'Fuel', gs.res(Resource.fuel), 'Each jump costs ${e.jumpCost} fuel.'),
              _Gauge(Icons.air, 'Life Support', gs.res(Resource.oxygen),
                  'Drains ${gs.damaged.contains(ShipSystem.lifeSupport) ? 8 : 4} per jump. At 0 the crew starts dying.'),
              _Gauge(Icons.restaurant_outlined, 'Rations', gs.res(Resource.rations),
                  'The crew eats ${gs.aliveCrew.length} per jump. At 0, trust and morale collapse.'),
              _Gauge(Icons.toll_outlined, 'Credits', gs.res(Resource.credits), 'Spend at trade posts and shipyards.', plain: true),
              if (gs.damaged.isNotEmpty)
                Tooltip(
                  message: 'Offline: ${gs.damaged.map((s) => s.label).join(', ')}. Open SHIP to repair.',
                  child: const Padding(
                    padding: EdgeInsets.only(left: Space.s),
                    child: TagChip('Damage', color: C.red, icon: Icons.warning_amber_rounded),
                  ),
                ),
            ]),
          ),
        ),
        IconBtn(Icons.menu_book_outlined, tooltip: 'Journal (J)', onPressed: onJournal),
        IconBtn(Icons.groups_outlined, tooltip: 'Crew (C)', onPressed: onCrew),
        IconBtn(Icons.rocket_launch_outlined, tooltip: 'Ship & cargo (S)', onPressed: onShip, badge: gs.damaged.isNotEmpty ? 1 : 0),
        IconBtn(Icons.settings_outlined, tooltip: 'Settings', onPressed: onSettings),
      ]),
    );
  }
}

class _Gauge extends StatelessWidget {
  final IconData icon;
  final String label;
  final int value;
  final String tip;
  final bool plain;
  const _Gauge(this.icon, this.label, this.value, this.tip, {this.plain = false});

  @override
  Widget build(BuildContext context) {
    final col = plain ? C.amber : C.forValue(value / 100);
    return Tooltip(
      message: '$label: $value\n$tip',
      child: Container(
        margin: const EdgeInsets.only(right: Space.l),
        child: Row(children: [
          Icon(icon, size: 18, color: col),
          const SizedBox(width: 6),
          Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label.toUpperCase(), style: T.label.copyWith(fontSize: 12, letterSpacing: 1)),
            Row(children: [
              Text(plain ? '₢$value' : '$value', style: T.numM.copyWith(color: plain ? C.text : col)),
              if (!plain) ...[
                const SizedBox(width: 6),
                SizedBox(
                  width: 44,
                  height: 4,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: LinearProgressIndicator(value: value / 100, color: col, backgroundColor: C.border),
                  ),
                ),
              ],
            ]),
          ]),
        ]),
      ),
    );
  }
}

// ─── Left column: objectives ─────────────────────────────────────────────────

class _LeftColumn extends StatelessWidget {
  final VoidCallback onOpenMissions;
  const _LeftColumn({required this.onOpenMissions});

  @override
  Widget build(BuildContext context) {
    final ctl = GameScope.of(context);
    final e = ctl.engine;
    final objs = e.objectives();
    final main = objs.where((o) => o.mission.type == MissionType.main).toList();
    final side = objs.where((o) => o.mission.type != MissionType.main).toList();
    return Container(
      decoration: BoxDecoration(color: C.bg.withAlpha(170), border: const Border(right: BorderSide(color: C.border))),
      child: ListView(padding: const EdgeInsets.all(Space.l), children: [
        SectionLabel('Current objective', color: C.amber, trailing: _MiniLink('All missions', onOpenMissions)),
        if (main.isEmpty) Text('No active story objective.', style: T.bodyS),
        for (final o in main) _ObjectiveCard(o),
        if (side.isNotEmpty) ...[
          const SizedBox(height: Space.l),
          const SectionLabel('Side missions', color: C.violet),
          for (final o in side) _ObjectiveCard(o, compact: true),
        ],
        const SizedBox(height: Space.l),
        const SectionLabel('Recent'),
        for (final l in ctl.gs.log.reversed.take(5))
          Padding(
            padding: const EdgeInsets.only(bottom: Space.s),
            child: Text(l.text, style: T.bodyS.copyWith(fontSize: 13), maxLines: 3, overflow: TextOverflow.ellipsis),
          ),
      ]),
    );
  }
}

class _MiniLink extends StatelessWidget {
  final String text;
  final VoidCallback onTap;
  const _MiniLink(this.text, this.onTap);
  @override
  Widget build(BuildContext context) => MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(onTap: onTap, child: Text(text, style: T.bodyS.copyWith(fontSize: 12, color: C.cyan))),
      );
}

class _ObjectiveCard extends StatelessWidget {
  final Objective o;
  final bool compact;
  const _ObjectiveCard(this.o, {this.compact = false});

  @override
  Widget build(BuildContext context) {
    final ctl = GameScope.of(context);
    final e = ctl.engine;
    final main = o.mission.type == MissionType.main;
    final targets = o.step.at.where((s) => e.isRevealed(s)).toList();
    final here = targets.contains(ctl.gs.location);
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.s),
      child: Panel(
        accent: main ? C.amber : C.violet,
        padding: EdgeInsets.all(compact ? Space.m : Space.l),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(o.mission.title.toUpperCase(), style: T.label.copyWith(fontSize: 12, color: main ? C.amber : C.violet)),
          const SizedBox(height: 4),
          Text(o.step.objective, style: (compact ? T.bodyS.copyWith(color: C.text) : T.bodyM).copyWith(fontWeight: FontWeight.w600)),
          if (!compact) ...[
            const SizedBox(height: 4),
            Text(o.step.hint, style: T.bodyS),
          ],
          if (targets.isNotEmpty && !here) ...[
            const SizedBox(height: Space.s),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final t in targets)
                Btn(kSystemById[t]!.name, dense: true, icon: Icons.my_location, kind: BtnKind.ghost, onPressed: () => ctl.select(t)),
            ]),
          ],
          if (here && o.step.scene == null) ...[
            const SizedBox(height: Space.s),
            Text('You are here.', style: T.bodyS.copyWith(color: C.green)),
          ],
        ]),
      ),
    );
  }
}

class _CompactObjective extends StatelessWidget {
  final VoidCallback onOpen;
  const _CompactObjective({required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final o = GameScope.of(context).engine.mainObjective;
    return Material(
      color: C.bgRaised,
      child: InkWell(
        onTap: onOpen,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: Space.l, vertical: Space.s),
          decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: C.border), left: BorderSide(color: C.amber, width: 3))),
          child: Row(children: [
            const Icon(Icons.flag_outlined, color: C.amber, size: 18),
            const SizedBox(width: Space.s),
            Expanded(
              child: Text(o == null ? 'No active objective' : o.step.objective, style: T.bodyS.copyWith(color: C.text), maxLines: 2),
            ),
            const Icon(Icons.chevron_right, color: C.textDim),
          ]),
        ),
      ),
    );
  }
}

// ─── Map area ────────────────────────────────────────────────────────────────

class _MapArea extends StatelessWidget {
  const _MapArea();
  @override
  Widget build(BuildContext context) => const StarMap();
}

// ─── Right column: location + jump planner ───────────────────────────────────

class _RightColumn extends StatelessWidget {
  final void Function(String) onJump;
  final void Function(Widget) open;
  final bool compact;
  const _RightColumn({required this.onJump, required this.open, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final ctl = GameScope.of(context);
    final location = _LocationCard(open: open);
    final planner = _JumpPlanner(onJump: onJump);
    final deco = BoxDecoration(
      color: C.bg.withAlpha(170),
      border: Border(left: compact ? BorderSide.none : const BorderSide(color: C.border), top: compact ? const BorderSide(color: C.border) : BorderSide.none),
    );
    if (compact) {
      return Container(
        decoration: deco,
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: SingleChildScrollView(padding: const EdgeInsets.all(Space.m), child: location)),
          Container(width: 1, color: C.border),
          Expanded(child: SingleChildScrollView(padding: const EdgeInsets.all(Space.m), child: planner)),
        ]),
      );
    }
    return Container(
      decoration: deco,
      child: ListView(padding: const EdgeInsets.all(Space.l), children: [
        location,
        const SizedBox(height: Space.xl),
        planner,
        if (ctl.engine.needsBeacon) ...[
          const SizedBox(height: Space.l),
          Panel(
            accent: C.red,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Out of fuel', style: T.h3.copyWith(color: C.red)),
              const SizedBox(height: 4),
              Text(
                ctl.engine.canTrade
                    ? 'Buy fuel at the trade post, or call for help.'
                    : 'You cannot make a jump. An emergency beacon will bring an Accord tender, at a cost.',
                style: T.bodyS,
              ),
              const SizedBox(height: Space.s),
              Btn('Emergency beacon', kind: BtnKind.danger, icon: Icons.sos_outlined, onPressed: () => showResult(context, ctl.act((e) => e.emergencyBeacon()))),
            ]),
          ),
        ],
      ]),
    );
  }
}

class _LocationCard extends StatelessWidget {
  final void Function(Widget) open;
  const _LocationCard({required this.open});

  @override
  Widget build(BuildContext context) {
    final ctl = GameScope.of(context);
    final e = ctl.engine;
    final sys = e.here;
    final offers = e.offers;
    final encounters = e.localEncounters;
    String? scanBlock;
    if (ctl.gs.scanned.contains(sys.id)) scanBlock = 'Already scanned.';
    if (ctl.gs.damaged.contains(ShipSystem.sensors)) scanBlock = 'Sensors offline. Repair them in SHIP.';
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SectionLabel('Current location'),
      Text(sys.name, style: T.h2),
      Text('${sys.subtitle} · Sector ${sys.sector}', style: T.bodyS),
      const SizedBox(height: Space.s),
      Wrap(spacing: 6, runSpacing: 6, children: [
        TagChip(sys.type.name, color: systemColor(sys.type)),
        if (sys.trade) const TagChip('Trade post', color: C.green, icon: Icons.storefront_outlined),
        if (sys.shipyard) const TagChip('Shipyard', color: C.cyan, icon: Icons.build_outlined),
        if (ctl.gs.scanned.contains(sys.id)) const TagChip('Scanned', color: C.violet),
      ]),
      const SizedBox(height: Space.m),
      Text(sys.description, style: T.bodyS.copyWith(color: C.text)),
      if (sys.npc != null) ...[
        const SizedBox(height: Space.s),
        Text('Contact: ${sys.npc}, ${sys.npcRole ?? ''}', style: T.bodyS),
      ],
      const SizedBox(height: Space.m),
      Wrap(spacing: Space.s, runSpacing: Space.s, children: [
        Btn(
          'Scan system',
          icon: Icons.radar,
          dense: true,
          tooltip: scanBlock ?? 'Survey this system for discoveries and salvage.',
          onPressed: scanBlock == null
              ? () {
                  final r = ctl.act((e) => e.scan(), ok: Sfx.tap);
                  if (r.ok && r.text != null) showResult(context, ActionResult(text: 'Scan logged: ${r.text}'));
                }
              : null,
        ),
        if (sys.trade || sys.shipyard)
          Btn(sys.trade ? 'Trade' : 'Shipyard', icon: Icons.storefront_outlined, dense: true, shortcut: 'T', onPressed: () => open(const TradePanel())),
        for (final s in encounters)
          Btn('Meet ${s.speaker ?? s.title}', icon: Icons.record_voice_over_outlined, dense: true, kind: BtnKind.story, onPressed: () => ctl.act((e) => e.meet(s.id))),
      ]),
      if (offers.isNotEmpty) ...[
        const SizedBox(height: Space.l),
        const SectionLabel('Missions available', color: C.violet),
        for (final m in offers)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.s),
            child: Panel(
              accent: C.violet,
              padding: const EdgeInsets.all(Space.m),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(m.title, style: T.bodyM.copyWith(fontWeight: FontWeight.w600)),
                    Text('${m.type.label} · ${m.giver}', style: T.bodyS.copyWith(fontSize: 12)),
                  ]),
                ),
                Btn('Briefing', dense: true, onPressed: () => open(BriefingView(mission: m, onAccept: () => ctl.act((e) => e.acceptMission(m.id))))),
              ]),
            ),
          ),
      ],
    ]);
  }
}

class _JumpPlanner extends StatelessWidget {
  final void Function(String) onJump;
  const _JumpPlanner({required this.onJump});

  @override
  Widget build(BuildContext context) {
    final ctl = GameScope.of(context);
    final e = ctl.engine;
    final sel = ctl.selected;
    final dests = e.destinations;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SectionLabel('Jump planner', trailing: Text('Fuel ${ctl.gs.res(Resource.fuel)} · cost ${e.jumpCost}/jump', style: T.numS)),
      if (e.mutinyImminent)
        Padding(
          padding: const EdgeInsets.only(bottom: Space.s),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.warning_amber_rounded, size: 16, color: C.red),
            const SizedBox(width: 6),
            Expanded(
              child: Text('The crew will mutiny if you jump now. Talk to them until average trust is ${GameEngine.mutinyTrust} or more.',
                  style: T.bodyS.copyWith(color: C.red)),
            ),
          ]),
        ),
      if (sel == null) ...[
        Text('Select a system on the map, or jump to a neighbour:', style: T.bodyS),
        const SizedBox(height: Space.s),
        for (final d in dests) _DestRow(id: d, onJump: onJump),
      ] else
        _SelectedDest(id: sel, onJump: onJump),
    ]);
  }
}

class _DestRow extends StatelessWidget {
  final String id;
  final void Function(String) onJump;
  const _DestRow({required this.id, required this.onJump});

  @override
  Widget build(BuildContext context) {
    final ctl = GameScope.of(context);
    final e = ctl.engine;
    final sys = kSystemById[id]!;
    final block = e.travelBlock(id);
    final known = e.visibility(id) == MapVisibility.visited || e.visibility(id) == MapVisibility.charted;
    final marker = e.objectiveMarkers[id];
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: C.bgRaised,
        borderRadius: BorderRadius.circular(4),
        child: InkWell(
          borderRadius: BorderRadius.circular(4),
          onTap: () => ctl.select(id),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.m, vertical: Space.s),
            child: Row(children: [
              if (marker != null) ...[Icon(Icons.flag, size: 14, color: marker ? C.amber : C.violet), const SizedBox(width: 6)],
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(known ? sys.name : 'Uncharted system', style: T.bodyM.copyWith(fontWeight: FontWeight.w600)),
                  Text(
                    block ?? (ctl.gs.visited.contains(id) ? 'Visited' : 'Not yet visited'),
                    style: T.bodyS.copyWith(fontSize: 12, color: block != null ? C.amber : C.textDim),
                    maxLines: 2,
                  ),
                ]),
              ),
              Btn('Jump', dense: true, kind: BtnKind.primary, onPressed: block == null ? () => onJump(id) : null),
            ]),
          ),
        ),
      ),
    );
  }
}

class _SelectedDest extends StatelessWidget {
  final String id;
  final void Function(String) onJump;
  const _SelectedDest({required this.id, required this.onJump});

  @override
  Widget build(BuildContext context) {
    final ctl = GameScope.of(context);
    final e = ctl.engine;
    final sys = kSystemById[id]!;
    final vis = e.visibility(id);
    final known = vis == MapVisibility.visited || vis == MapVisibility.charted;
    final adjacent = e.here.lanes.contains(id);
    final block = adjacent ? e.travelBlock(id) : null;
    final route = adjacent ? null : e.route(id);
    final marker = e.objectiveMarkers[id];
    final objs = e.objectives().where((o) => o.step.at.contains(id)).toList();

    return Panel(
      accent: C.cyan,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(known ? sys.name : 'Uncharted system', style: T.h3)),
          IconBtn(Icons.close, tooltip: 'Clear selection (Esc)', onPressed: () => ctl.select(null)),
        ]),
        if (known) Text('${sys.subtitle} · Sector ${sys.sector}', style: T.bodyS),
        if (known && ctl.gs.visited.contains(id)) ...[
          const SizedBox(height: Space.s),
          Wrap(spacing: 6, runSpacing: 6, children: [
            if (sys.trade) const TagChip('Trade post', color: C.green),
            if (sys.shipyard) const TagChip('Shipyard', color: C.cyan),
            if (!ctl.gs.scanned.contains(id)) const TagChip('Not scanned', color: C.violet),
          ]),
        ],
        if (!known) Text('Jump closer to chart this system.', style: T.bodyS),
        for (final o in objs)
          Padding(
            padding: const EdgeInsets.only(top: Space.s),
            child: Row(children: [
              Icon(Icons.flag, size: 14, color: marker == true && o.mission.type == MissionType.main ? C.amber : C.violet),
              const SizedBox(width: 6),
              Expanded(child: Text(o.step.objective, style: T.bodyS.copyWith(color: C.text))),
            ]),
          ),
        const SizedBox(height: Space.m),
        if (adjacent) ...[
          if (block != null)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.s),
              child: Row(children: [
                const Icon(Icons.block, size: 15, color: C.amber),
                const SizedBox(width: 6),
                Expanded(child: Text(block, style: T.bodyS.copyWith(color: C.amber))),
              ]),
            ),
          Text(
            'Jump cost: ${e.jumpCost} fuel, ${ctl.gs.damaged.contains(ShipSystem.lifeSupport) ? 8 : 4} life support, ${ctl.gs.aliveCrew.length} rations, 1 day.',
            style: T.bodyS,
          ),
          if (!ctl.gs.travelledLanes.contains(GameState.laneKey(ctl.gs.location, id)))
            Text('First crossing of this lane: expect the unexpected.', style: T.bodyS.copyWith(fontSize: 12, color: C.textFaint)),
          const SizedBox(height: Space.m),
          Btn('Jump to ${known ? sys.name : 'system'}', kind: BtnKind.primary, icon: Icons.rocket_launch, expand: true, onPressed: block == null ? () => onJump(id) : null),
        ] else if (id == ctl.gs.location)
          Text('You are here.', style: T.bodyS)
        else if (route != null) ...[
          Text('No direct lane. Shortest route (${route.length} jumps):', style: T.bodyS),
          const SizedBox(height: 4),
          Text(
            route.map((r) => e.visibility(r) == MapVisibility.unknown ? '?' : kSystemById[r]!.name).join('  →  '),
            style: T.bodyS.copyWith(color: C.text),
          ),
          const SizedBox(height: Space.m),
          Builder(builder: (context) {
            final first = route.first;
            final b = e.travelBlock(first);
            return Btn('Jump toward it: ${kSystemById[first]!.name}', icon: Icons.east, expand: true, tooltip: b, onPressed: b == null ? () => onJump(first) : null);
          }),
        ] else
          Text(
            id == 'accordprime' && !kAccordPrimeGate.test(ctl.gs) ? kAccordPrimeGate.reason : 'No known route to this system.',
            style: T.bodyS.copyWith(color: C.amber),
          ),
      ]),
    );
  }
}

// ─── Crew strip ──────────────────────────────────────────────────────────────

class _CrewStrip extends StatelessWidget {
  final void Function(String) onOpen;
  const _CrewStrip({required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final ctl = GameScope.of(context);
    final gs = ctl.gs;
    final tension = gs.stat(Stat.tension);
    return Container(
      height: 76,
      decoration: BoxDecoration(color: C.bgRaised.withAlpha(240), border: const Border(top: BorderSide(color: C.border))),
      padding: const EdgeInsets.symmetric(horizontal: Space.l),
      child: Row(children: [
        Tooltip(
          message: 'Average crew trust ${gs.avgLoyalty.round()}. Below ${GameEngine.mutinyTrust}, the crew mutinies on the next jump.\n'
              'Ship tension $tension. High tension erodes trust each jump.',
          child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
            gs.avgLoyalty < GameEngine.mutinyWarnTrust
                ? Text('MUTINY RISK', style: T.label.copyWith(fontSize: 12, color: C.red))
                : Text('CREW', style: T.label.copyWith(fontSize: 12)),
            Text('Trust ${gs.avgLoyalty.round()}', style: T.numS.copyWith(color: C.forValue(gs.avgLoyalty / 100))),
            Text('Tension $tension', style: T.numS.copyWith(color: C.forValue(1 - tension / 100))),
          ]),
        ),
        const SizedBox(width: Space.l),
        Expanded(
          child: ListView(scrollDirection: Axis.horizontal, children: [
            for (final c in gs.aliveCrew) _CrewChip(member: c, onTap: () => onOpen(c.id)),
          ]),
        ),
      ]),
    );
  }
}

class _CrewChip extends StatelessWidget {
  final CrewMember member;
  final VoidCallback onTap;
  const _CrewChip({required this.member, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final d = kCrew[member.id]!;
    final ctl = GameScope.of(context);
    final canTalk = ctl.engine.canTalk(member.id);
    return Tooltip(
      message: '${d.name} · ${d.role}\nTrust ${member.loyalty} (${member.trustLabel}) · Morale ${member.moraleLabel} · Stress ${member.stressLabel}'
          '${member.injured ? '\nInjured' : ''}${canTalk ? '\nHas something to say today.' : ''}',
      child: Padding(
        padding: const EdgeInsets.only(right: Space.s, top: 10, bottom: 10),
        child: Material(
          color: C.panel,
          borderRadius: BorderRadius.circular(6),
          child: InkWell(
            borderRadius: BorderRadius.circular(6),
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: Space.s),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(6), border: Border.all(color: C.border)),
              child: Row(children: [
                CrewAvatar(member.id, size: 34, injured: member.injured),
                const SizedBox(width: Space.s),
                Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Text(d.shortName, style: T.bodyS.copyWith(color: C.text, fontWeight: FontWeight.w600)),
                    if (canTalk) ...[const SizedBox(width: 4), const Icon(Icons.chat_bubble, size: 10, color: C.cyan)],
                  ]),
                  Row(children: [
                    Icon(dutyIcon(member.duty), size: 12, color: C.textFaint),
                    const SizedBox(width: 3),
                    Text(member.duty?.label ?? 'Off duty', style: T.bodyS.copyWith(fontSize: 12)),
                  ]),
                  const SizedBox(height: 3),
                  SizedBox(
                    width: 70,
                    height: 3,
                    child: LinearProgressIndicator(value: member.loyalty / 100, color: C.forValue(member.loyalty / 100), backgroundColor: C.border),
                  ),
                ]),
                const SizedBox(width: Space.xs),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Toasts ──────────────────────────────────────────────────────────────────

class _ToastLayer extends StatefulWidget {
  const _ToastLayer();
  @override
  State<_ToastLayer> createState() => _ToastLayerState();
}

class _ToastLayerState extends State<_ToastLayer> {
  final List<(Notice, int)> _shown = [];
  final List<Timer> _timers = [];
  int _id = 0;

  @override
  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctl = GameScope.of(context);
    while (ctl.toasts.isNotEmpty) {
      final n = ctl.takeToast()!;
      final id = _id++;
      _shown.add((n, id));
      _timers.add(Timer(Duration(milliseconds: n.kind == NoticeKind.chapter ? 6000 : 4500), () {
        if (mounted) setState(() => _shown.removeWhere((x) => x.$2 == id));
      }));
    }
    final visible = _shown.length > 4 ? _shown.sublist(_shown.length - 4) : _shown;
    return IgnorePointer(
      child: SizedBox(
        width: 340,
        child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          for (final (n, id) in visible)
            Padding(
              key: ValueKey(id),
              padding: const EdgeInsets.only(bottom: Space.s),
              child: _Toast(n),
            ),
        ]),
      ),
    );
  }
}

class _Toast extends StatelessWidget {
  final Notice n;
  const _Toast(this.n);

  @override
  Widget build(BuildContext context) {
    final (col, icon) = switch (n.kind) {
      NoticeKind.mission => (C.cyan, Icons.flag_outlined),
      NoticeKind.chapter => (C.amber, Icons.auto_stories_outlined),
      NoticeKind.rank => (C.amber, Icons.military_tech_outlined),
      NoticeKind.discovery => (C.violet, Icons.travel_explore),
      NoticeKind.crew => (C.green, Icons.person_add_alt),
      NoticeKind.warning => (C.red, Icons.warning_amber_rounded),
      NoticeKind.info => (C.textDim, Icons.info_outline),
    };
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 220),
      builder: (_, v, child) => Opacity(opacity: v, child: Transform.translate(offset: Offset(20 * (1 - v), 0), child: child)),
      child: Container(
        padding: const EdgeInsets.all(Space.m),
        decoration: BoxDecoration(
          color: C.panelHi,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: col.withAlpha(140)),
          boxShadow: const [BoxShadow(color: Color(0x80000000), blurRadius: 12)],
        ),
        child: Row(children: [
          Icon(icon, color: col, size: 18),
          const SizedBox(width: Space.s),
          Expanded(
            child: Text(n.text, style: (n.kind == NoticeKind.chapter ? T.h3.copyWith(fontSize: 16, color: C.amber) : T.bodyS.copyWith(color: C.text))),
          ),
        ]),
      ),
    );
  }
}

// ─── First-run tutorial ──────────────────────────────────────────────────────

class _Tutorial extends StatefulWidget {
  const _Tutorial();
  @override
  State<_Tutorial> createState() => _TutorialState();
}

class _TutorialState extends State<_Tutorial> {
  int _step = 0;
  static const _steps = [
    ('Your objective', 'The amber card on the left tells you what to do next. An amber diamond on the map marks where to go.'),
    ('Navigating', 'Click a system on the map, or use the Jump Planner on the right. Every jump costs fuel, life support, rations and a day.'),
    ('Your crew', 'Your crew sits along the bottom. Talk to them and assign their stations. Their trust shapes how the story ends.'),
    ('Decisions', 'When something happens you choose how to respond. Skill checks show their odds. Locked options tell you what they need.'),
  ];

  @override
  Widget build(BuildContext context) {
    final ctl = GameScope.of(context);
    final (title, text) = _steps[_step];
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 520),
      child: Panel(
        accent: C.cyan,
        color: C.panelHi,
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text('BRIDGE ORIENTATION ${_step + 1}/${_steps.length}', style: T.label.copyWith(color: C.cyan, fontSize: 12)),
            const Spacer(),
            _MiniLink('Skip', () => ctl.updateSettings((s) => s.tutorialDone = true)),
          ]),
          const SizedBox(height: Space.xs),
          Text(title, style: T.h3),
          const SizedBox(height: Space.xs),
          Text(text, style: T.bodyM),
          const SizedBox(height: Space.m),
          Align(
            alignment: Alignment.centerRight,
            child: Btn(
              _step == _steps.length - 1 ? 'Got it' : 'Next',
              kind: BtnKind.primary,
              dense: true,
              onPressed: () {
                if (_step == _steps.length - 1) {
                  ctl.updateSettings((s) => s.tutorialDone = true);
                } else {
                  setState(() => _step++);
                }
              },
            ),
          ),
        ]),
      ),
    );
  }
}
