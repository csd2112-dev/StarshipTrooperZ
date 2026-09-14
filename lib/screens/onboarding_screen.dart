import 'package:flutter/material.dart';
import '../models/game_state.dart';
import '../widgets/starfield_painter.dart';
import 'galaxy_map_screen.dart';

class OnboardingScreen extends StatefulWidget {
  final GameState gameState;
  const OnboardingScreen({super.key, required this.gameState});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with TickerProviderStateMixin {
  late AnimationController _starCtrl;
  late List<StarData> _stars;
  late AnimationController _fadeCtrl;

  GameState get _gs => widget.gameState;
  int _step = 0;
  static const _totalSteps = 4;

  // Track which crew member's duty picker is open
  String? _openDutyFor;

  @override
  void initState() {
    super.initState();
    _stars = generateStars(100, seed: 42);
    _starCtrl =
        AnimationController(vsync: this, duration: const Duration(seconds: 80))
          ..repeat();
    _fadeCtrl =
        AnimationController(vsync: this, duration: const Duration(milliseconds: 300));
    _fadeCtrl.forward();
  }

  @override
  void dispose() {
    _starCtrl.dispose();
    _fadeCtrl.dispose();
    super.dispose();
  }

  bool get _canAdvance {
    if (_step == 2) {
      return _gs.crew
          .where((c) => c.isAlive)
          .every((c) => c.assignedDuty != null);
    }
    return true;
  }

  int get _assignedCount =>
      _gs.crew.where((c) => c.isAlive && c.assignedDuty != null).length;
  int get _totalCrew => _gs.crew.where((c) => c.isAlive).length;

  void _next() {
    if (!_canAdvance) return;
    if (_step < _totalSteps - 1) {
      setState(() {
        _step++;
        _openDutyFor = null;
      });
    } else {
      _launch();
    }
  }

  void _back() {
    if (_step > 0) setState(() { _step--; _openDutyFor = null; });
  }

  void _launch() {
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, a, __) => GalaxyMapScreen(gameState: _gs),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 800),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          AnimatedBuilder(
            animation: _starCtrl,
            builder: (_, __) => CustomPaint(
              painter: StarfieldPainter(stars: _stars, offset: _starCtrl.value),
              child: const SizedBox.expand(),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                _buildHeader(),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 280),
                    child: KeyedSubtree(
                      key: ValueKey(_step),
                      child: _buildStep(),
                    ),
                  ),
                ),
                _buildFooter(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Header ──────────────────────────────────────────────────────────────────

  Widget _buildHeader() {
    final labels = ['BRIEFING', 'SHIP STATUS', 'CREW STATIONS', 'PRE-LAUNCH'];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.black.withAlpha(170),
        border: Border(
            bottom: BorderSide(color: const Color(0xFF00FF88).withAlpha(60))),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Text('PRE-MISSION STAGING',
                  style: TextStyle(
                      fontSize: 9,
                      letterSpacing: 5,
                      color: Color(0xFF00FF88),
                      fontWeight: FontWeight.bold)),
              const Spacer(),
              Text('CMD. ${_gs.commanderName.toUpperCase()}',
                  style: TextStyle(
                      fontSize: 10,
                      letterSpacing: 2,
                      color: Colors.white.withAlpha(130))),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: List.generate(_totalSteps, (i) {
              final done = i < _step;
              final active = i == _step;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: i < _totalSteps - 1 ? 6 : 0),
                  child: Column(
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        height: 3,
                        decoration: BoxDecoration(
                          color: done
                              ? const Color(0xFF00FF88)
                              : active
                                  ? const Color(0xFF00FF88).withAlpha(180)
                                  : Colors.white.withAlpha(25),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        labels[i],
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 7,
                          letterSpacing: 1.5,
                          color: active
                              ? Colors.white
                              : done
                                  ? const Color(0xFF00FF88)
                                  : Colors.white.withAlpha(40),
                          fontWeight: active ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  // ── Steps ───────────────────────────────────────────────────────────────────

  Widget _buildStep() {
    return switch (_step) {
      0 => _buildBriefing(),
      1 => _buildShipStatus(),
      2 => _buildCrewStations(),
      _ => _buildPreLaunch(),
    };
  }

  // Step 0 — Mission Briefing
  Widget _buildBriefing() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _DocHeader('ACCORD COMMAND — CLASSIFIED OPERATIONAL ORDER'),
              const SizedBox(height: 22),
              _DocSection('MISSION', '''Deliver the xenodata payload to Accord Prime. Transit through contested space. Maintain ship and crew operational readiness throughout the journey.'''),
              const SizedBox(height: 14),
              _DocSection('ROUTE', '''You will navigate a star map containing multiple systems connected by transit lanes. Each system contains hazards, supply nodes, and alien contacts. Your destination — Accord Prime — is currently locked and will only become accessible once you have proven your ship and crew worthy.'''),
              const SizedBox(height: 14),
              _DocSection('CREW', '''Your crew consists of citizens (Accord loyalists) and civilians (evacuees). Both are critical. Citizens enforce order. Civilians resist authority. Manage tension carefully — a crew mutiny ends the mission.'''),
              const SizedBox(height: 14),
              _DocSection('RESOURCES', '''Monitor Hull, Fuel, Oxygen, Rations, and Credits at all times. Resources deplete with every jump. Plan your route. Use trade posts when available. Depletion of any critical resource is a mission-ending event.'''),
              const SizedBox(height: 14),
              _DocSection('WHAT TO EXPECT', '''• Transit events occur between systems — some grant bonuses, others cause damage.\n• Encounters at each system test your decisions.\n• Your choices shape your crew's psychology and the mission's outcome.\n• There is no save. Closing the browser resets your run.'''),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFF00FF88).withAlpha(80)),
                  color: const Color(0xFF00FF88).withAlpha(8),
                ),
                child: const Text(
                  '"You were selected for this command because you can be trusted to follow orders. Whether that remains true at journey\'s end is yet to be determined."\n\n— Director Oslo, Accord Attaché',
                  style: TextStyle(
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                      height: 1.7,
                      color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Step 1 — Ship Status / UI Tour
  Widget _buildShipStatus() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _DocHeader('UES VEKTARA — DEPARTURE MANIFEST'),
              const SizedBox(height: 22),
              _InfoBox(
                icon: '◈',
                title: 'SHIP RESOURCES',
                body: 'The left sidebar tracks your ship\'s vital systems. Hull, Fuel, and Oxygen are critical — if any reaches zero, the mission ends. Rations deplete each jump. Ammo and Medicine are consumed by encounters.',
                color: const Color(0xFF00AAFF),
              ),
              const SizedBox(height: 10),
              _buildShipSnapshot(),
              const SizedBox(height: 18),
              _InfoBox(
                icon: '◆',
                title: 'CREW',
                body: 'The right sidebar shows your crew. Each member has Loyalty, Fear, and Hope. Tap a crew card to talk to them, gift supplies, or assign a ship duty. Crew with duties provide passive bonuses every sector.',
                color: const Color(0xFF00FF88),
              ),
              const SizedBox(height: 10),
              _buildCrewSnapshot(),
              const SizedBox(height: 18),
              _InfoBox(
                icon: '◉',
                title: 'TRANSIT EVENTS',
                body: 'Diamond markers on the galaxy map show events along your path.\n  ◆ GREEN = bonus or supply pickup\n  ◆ ORANGE = mixed intel or minor hazard\n  ◆ RED = serious hazard — these get worse near sector 4–5.',
                color: const Color(0xFFFFAA00),
              ),
              const SizedBox(height: 18),
              _InfoBox(
                icon: '▶',
                title: 'ACCORD PRIME',
                body: 'Your final destination is ACCORD PRIME — shown at the far end of the map, locked in red-purple. You cannot navigate there directly. You must build up your ship, crew, and resources across the journey before the route becomes accessible.',
                color: const Color(0xFFCC88FF),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildShipSnapshot() {
    final bars = [
      ('HULL',    _gs.hull,    _gs.maxHull,    const Color(0xFF00FF88)),
      ('FUEL',    _gs.fuel,    _gs.maxFuel,    const Color(0xFF00AAFF)),
      ('OXYGEN',  _gs.oxygen,  _gs.maxOxygen,  const Color(0xFF44DDFF)),
      ('RATIONS', _gs.rations, _gs.maxRations, const Color(0xFFFFAA00)),
    ];
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.black.withAlpha(100),
        border: Border.all(color: Colors.white.withAlpha(20)),
      ),
      child: Column(
        children: bars.map((b) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(children: [
            SizedBox(
              width: 70,
              child: Text(b.$1,
                  style: TextStyle(fontSize: 9, letterSpacing: 2, color: Colors.white.withAlpha(130))),
            ),
            Expanded(
              child: LinearProgressIndicator(
                value: (b.$2 / b.$3).clamp(0.0, 1.0),
                backgroundColor: Colors.white.withAlpha(20),
                color: b.$4,
                minHeight: 4,
                borderRadius: BorderRadius.zero,
              ),
            ),
            const SizedBox(width: 8),
            Text('${b.$2}/${b.$3}',
                style: TextStyle(fontSize: 9, color: Colors.white.withAlpha(80))),
          ]),
        )).toList(),
      ),
    );
  }

  Widget _buildCrewSnapshot() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.black.withAlpha(100),
        border: Border.all(color: Colors.white.withAlpha(20)),
      ),
      child: Column(
        children: _gs.crew.where((c) => c.isAlive).map((c) {
          final isCit = c.status == CrewStatus.citizen;
          final sColor = isCit ? const Color(0xFF00AAFF) : const Color(0xFFFFAA00);
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(children: [
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(c.name,
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                  Text(c.role,
                      style: TextStyle(fontSize: 9, color: Colors.white.withAlpha(110))),
                ],
              )),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  border: Border.all(color: sColor.withAlpha(150)),
                  color: sColor.withAlpha(18),
                ),
                child: Text(c.statusLabel,
                    style: TextStyle(fontSize: 8, color: sColor)),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 60,
                child: LinearProgressIndicator(
                  value: c.loyalty / 100,
                  backgroundColor: Colors.white.withAlpha(20),
                  color: const Color(0xFF00FF88),
                  minHeight: 3,
                  borderRadius: BorderRadius.zero,
                ),
              ),
            ]),
          );
        }).toList(),
      ),
    );
  }

  // Step 2 — Crew Stations (required)
  Widget _buildCrewStations() {
    final alive = _gs.crew.where((c) => c.isAlive).toList();
    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _DocHeader('CREW STATION ASSIGNMENTS — REQUIRED BEFORE DEPARTURE'),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: _canAdvance
                      ? const Color(0xFF00FF88).withAlpha(15)
                      : const Color(0xFFFFAA00).withAlpha(15),
                  border: Border.all(
                    color: _canAdvance
                        ? const Color(0xFF00FF88).withAlpha(80)
                        : const Color(0xFFFFAA00).withAlpha(80),
                  ),
                ),
                child: Row(children: [
                  Text(
                    _canAdvance
                        ? '✓  ALL CREW ASSIGNED — READY TO PROCEED'
                        : '⚠  ASSIGN ALL CREW BEFORE PROCEEDING  •  $_assignedCount / $_totalCrew assigned',
                    style: TextStyle(
                      fontSize: 9,
                      letterSpacing: 2,
                      fontWeight: FontWeight.bold,
                      color: _canAdvance
                          ? const Color(0xFF00FF88)
                          : const Color(0xFFFFAA00),
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 22),
              ...alive.map((c) => _buildDutyRow(c)),
              const SizedBox(height: 16),
              _DocSection('DUTY EFFECTS',
                  'Each assigned duty grants a passive bonus every sector:\n'
                  '  SECURITY → −3 civilian tension\n'
                  '  NAVIGATION → +2 fuel per jump\n'
                  '  MEDICAL → −4 crew trauma\n'
                  '  ENGINEERING → +3 hull repair\n'
                  '  INTELLIGENCE → +5 alien knowledge (all species)'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDutyRow(CrewMember c) {
    final isOpen = _openDutyFor == c.name;
    final isCit = c.status == CrewStatus.citizen;
    final sColor = isCit ? const Color(0xFF00AAFF) : const Color(0xFFFFAA00);
    final assigned = c.assignedDuty != null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Crew header row
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: assigned
                  ? const Color(0xFF00FF88).withAlpha(8)
                  : Colors.black.withAlpha(80),
              border: Border.all(
                color: assigned
                    ? const Color(0xFF00FF88).withAlpha(60)
                    : Colors.white.withAlpha(20),
              ),
            ),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(c.name,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                  Text(c.role,
                      style: TextStyle(fontSize: 9, color: Colors.white.withAlpha(110))),
                ]),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  border: Border.all(color: sColor.withAlpha(150)),
                ),
                child: Text(c.statusLabel, style: TextStyle(fontSize: 8, color: sColor)),
              ),
              const SizedBox(width: 12),
              // Duty status / pick button
              GestureDetector(
                onTap: () => setState(() => _openDutyFor = isOpen ? null : c.name),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    border: Border.all(
                        color: assigned
                            ? const Color(0xFFCC88FF).withAlpha(180)
                            : const Color(0xFFFFAA00).withAlpha(180)),
                    color: assigned
                        ? const Color(0xFFCC88FF).withAlpha(15)
                        : const Color(0xFFFFAA00).withAlpha(10),
                  ),
                  child: Text(
                    assigned ? c.assignedDuty!.label.toUpperCase() : 'ASSIGN STATION',
                    style: TextStyle(
                      fontSize: 9,
                      letterSpacing: 2,
                      fontWeight: FontWeight.bold,
                      color: assigned
                          ? const Color(0xFFCC88FF)
                          : const Color(0xFFFFAA00),
                    ),
                  ),
                ),
              ),
            ]),
          ),
          // Duty picker (expanded)
          if (isOpen)
            Container(
              decoration: BoxDecoration(
                border: Border(
                  left: BorderSide(color: const Color(0xFFCC88FF).withAlpha(80)),
                  right: BorderSide(color: const Color(0xFFCC88FF).withAlpha(80)),
                  bottom: BorderSide(color: const Color(0xFFCC88FF).withAlpha(80)),
                ),
              ),
              child: Column(
                children: CrewDuty.values.map((d) {
                  final sel = c.assignedDuty == d;
                  return GestureDetector(
                    onTap: () => setState(() {
                      c.assignedDuty = d;
                      _openDutyFor = null;
                    }),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: sel
                            ? const Color(0xFFCC88FF).withAlpha(20)
                            : Colors.transparent,
                        border: Border(
                            bottom: BorderSide(
                                color: Colors.white.withAlpha(10))),
                      ),
                      child: Row(children: [
                        if (sel)
                          const Padding(
                            padding: EdgeInsets.only(right: 8),
                            child: Text('◆',
                                style: TextStyle(
                                    fontSize: 9, color: Color(0xFFCC88FF))),
                          ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(d.label,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: sel
                                        ? const Color(0xFFCC88FF)
                                        : Colors.white,
                                  )),
                              Text(d.description,
                                  style: TextStyle(
                                      fontSize: 10,
                                      color: Colors.white.withAlpha(100),
                                      height: 1.4)),
                            ],
                          ),
                        ),
                      ]),
                    ),
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }

  // Step 3 — Pre-launch summary
  Widget _buildPreLaunch() {
    final hullPct = (_gs.hull / _gs.maxHull * 100).round();
    final fuelJumps = (_gs.fuel / 5).floor();
    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 580),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _DocHeader('PRE-LAUNCH CHECKLIST — ${_gs.startingPort.displayName.toUpperCase()}'),
              const SizedBox(height: 22),
              // Ship summary
              _CheckRow('Hull integrity', '$hullPct%', hullPct >= 60),
              _CheckRow('Fuel reserves', '~$fuelJumps jumps', fuelJumps >= 5),
              _CheckRow('Crew size', '${_gs.aliveCount} crew', _gs.aliveCount >= 3),
              _CheckRow('Crew duties', '$_assignedCount / $_totalCrew assigned', _assignedCount == _totalCrew),
              _CheckRow('Rations', '${_gs.rations} units', _gs.rations >= 20),
              const SizedBox(height: 20),
              // Crew duty summary
              _DocSection('CREW MANIFEST', ''),
              const SizedBox(height: 8),
              ..._gs.crew.where((c) => c.isAlive).map((c) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(children: [
                  Expanded(child: Text(c.name,
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold))),
                  Text(c.role,
                      style: TextStyle(fontSize: 9, color: Colors.white.withAlpha(90))),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      border: Border.all(color: const Color(0xFFCC88FF).withAlpha(140)),
                    ),
                    child: Text(c.assignedDuty!.label.toUpperCase(),
                        style: const TextStyle(
                            fontSize: 8, letterSpacing: 1, color: Color(0xFFCC88FF))),
                  ),
                ]),
              )),
              const SizedBox(height: 28),
              // Final warning
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFF00FF88).withAlpha(60)),
                  color: const Color(0xFF00FF88).withAlpha(6),
                ),
                child: const Text(
                  'Once you depart, there is no returning to this staging area.\nThe mission ends only at Accord Prime — or in failure.',
                  style: TextStyle(fontSize: 11, height: 1.7, color: Colors.white),
                ),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: _launch,
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFF00FF88), width: 1.5),
                    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
                    padding: const EdgeInsets.symmetric(vertical: 18),
                  ),
                  child: const Text(
                    '◉  INITIATE MISSION',
                    style: TextStyle(
                      fontSize: 14,
                      letterSpacing: 5,
                      color: Color(0xFF00FF88),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Footer ───────────────────────────────────────────────────────────────────

  Widget _buildFooter() {
    final isLast = _step == _totalSteps - 1;
    final blocked = !_canAdvance;

    return Container(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
      decoration: BoxDecoration(
        color: Colors.black.withAlpha(160),
        border: Border(
            top: BorderSide(color: const Color(0xFF00FF88).withAlpha(40))),
      ),
      child: Row(
        children: [
          // Back
          if (_step > 0)
            OutlinedButton(
              onPressed: _back,
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: Colors.white.withAlpha(80)),
                shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              ),
              child: Text('← BACK',
                  style: TextStyle(
                      fontSize: 10,
                      letterSpacing: 2,
                      color: Colors.white.withAlpha(130))),
            ),
          const Spacer(),
          // Hint text when blocked
          if (blocked)
            Padding(
              padding: const EdgeInsets.only(right: 14),
              child: Text('Assign all crew stations to proceed',
                  style: TextStyle(
                      fontSize: 9,
                      letterSpacing: 1,
                      color: const Color(0xFFFFAA00).withAlpha(180))),
            ),
          // Next / skip to launch
          if (!isLast)
            OutlinedButton(
              onPressed: blocked ? null : _next,
              style: OutlinedButton.styleFrom(
                side: BorderSide(
                    color: blocked
                        ? Colors.white.withAlpha(30)
                        : const Color(0xFF00FF88)),
                shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
              child: Text(
                'NEXT →',
                style: TextStyle(
                  fontSize: 10,
                  letterSpacing: 2,
                  fontWeight: FontWeight.bold,
                  color: blocked
                      ? Colors.white.withAlpha(30)
                      : const Color(0xFF00FF88),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ── Sub-widgets ───────────────────────────────────────────────────────────────

class _DocHeader extends StatelessWidget {
  final String text;
  const _DocHeader(this.text);

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Container(width: 3, height: 10, color: const Color(0xFF00FF88)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text,
              style: const TextStyle(
                  fontSize: 8,
                  letterSpacing: 3,
                  color: Color(0xFF00FF88),
                  fontWeight: FontWeight.bold)),
        ),
      ]),
      const SizedBox(height: 6),
      Container(height: 1, color: const Color(0xFF00FF88).withAlpha(40)),
    ]);
  }
}

class _DocSection extends StatelessWidget {
  final String heading;
  final String body;
  const _DocSection(this.heading, this.body);

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(heading,
          style: const TextStyle(
              fontSize: 9,
              letterSpacing: 3,
              fontWeight: FontWeight.bold,
              color: Color(0xFF00FF88))),
      const SizedBox(height: 6),
      Text(body,
          style: const TextStyle(fontSize: 12, height: 1.7, color: Colors.white)),
    ]);
  }
}

class _InfoBox extends StatelessWidget {
  final String icon;
  final String title;
  final String body;
  final Color color;
  const _InfoBox({required this.icon, required this.title, required this.body, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        border: Border.all(color: color.withAlpha(60)),
        color: color.withAlpha(8),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(icon, style: TextStyle(fontSize: 16, color: color)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title,
                style: TextStyle(
                    fontSize: 9,
                    letterSpacing: 2,
                    fontWeight: FontWeight.bold,
                    color: color)),
            const SizedBox(height: 5),
            Text(body,
                style: const TextStyle(fontSize: 11, height: 1.6, color: Colors.white)),
          ]),
        ),
      ]),
    );
  }
}

class _CheckRow extends StatelessWidget {
  final String label;
  final String value;
  final bool ok;
  const _CheckRow(this.label, this.value, this.ok);

  @override
  Widget build(BuildContext context) {
    final color = ok ? const Color(0xFF00FF88) : const Color(0xFFFFAA00);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(children: [
        Text(ok ? '✓' : '!', style: TextStyle(fontSize: 12, color: color)),
        const SizedBox(width: 10),
        Expanded(
          child: Text(label,
              style: TextStyle(fontSize: 11, color: Colors.white.withAlpha(160))),
        ),
        Text(value,
            style: TextStyle(
                fontSize: 11, fontWeight: FontWeight.bold, color: color)),
      ]),
    );
  }
}
