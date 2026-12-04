// Story overlays: decisions, their outcomes, jump reports, hails, briefings.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/game_controller.dart';
import '../content/crew.dart';
import '../content/galaxy.dart';
import '../core/engine.dart';
import '../core/model.dart';
import '../core/rules.dart';
import 'theme.dart';
import 'widgets.dart';

Color sceneAccent(SceneKind k) => switch (k) {
      SceneKind.story => C.amber,
      SceneKind.mission => C.violet,
      SceneKind.encounter => C.cyan,
      SceneKind.crew => C.green,
      SceneKind.discovery => C.violet,
    };

Color approachColor(Approach a) => switch (a) {
      Approach.tactical => C.red,
      Approach.diplomatic => C.cyan,
      Approach.moral => C.green,
      Approach.scientific => C.violet,
      Approach.crew => const Color(0xFFE6A26B),
      Approach.command => C.amber,
    };

/// Overlay frame shared by all story cards: dimmed map, centred card.
class StoryFrame extends StatelessWidget {
  final Widget child;
  final Color accent;
  final double maxWidth;
  const StoryFrame({super.key, required this.child, this.accent = C.cyan, this.maxWidth = 780});

  @override
  Widget build(BuildContext context) => Container(
        color: const Color(0xC0000000),
        alignment: Alignment.center,
        padding: const EdgeInsets.all(Space.l),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Material(
            color: C.panel,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: BorderSide(color: accent.withAlpha(120))),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Container(height: 3, color: accent),
              Flexible(child: SingleChildScrollView(padding: const EdgeInsets.all(Space.xl), child: child)),
            ]),
          ),
        ),
      );
}

class SpeakerRow extends StatelessWidget {
  final String speaker;
  const SpeakerRow(this.speaker, {super.key});

  @override
  Widget build(BuildContext context) {
    final def = kCrew[speaker];
    final ctl = GameScope.read(context);
    return Row(children: [
      def != null
          ? CrewAvatar(speaker, size: 44, injured: ctl.gs.crewById(speaker)?.injured ?? false)
          : NpcAvatar(speaker, size: 44),
      const SizedBox(width: Space.m),
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(def?.name ?? speaker, style: T.h3),
        if (def != null) Text(def.role, style: T.bodyS),
      ]),
    ]);
  }
}

// ─── Decision ────────────────────────────────────────────────────────────────

class SceneView extends StatefulWidget {
  final Scene scene;

  /// [performer] is who attempts a check (a crew id or GameEngine.commander);
  /// null lets the best-qualified person do it.
  final void Function(String optionId, String? performer) onChoose;
  const SceneView({super.key, required this.scene, required this.onChoose});

  @override
  State<SceneView> createState() => _SceneViewState();
}

class _SceneViewState extends State<SceneView> {
  /// Option id → the performer the player picked for its check.
  final _picked = <String, String>{};

  void _choose(OptionView v) {
    if (v.locked) return;
    widget.onChoose(v.option.id, _picked[v.option.id]);
  }

  @override
  Widget build(BuildContext context) {
    final ctl = GameScope.of(context);
    final e = ctl.engine;
    final scene = widget.scene;
    final views = e.optionsFor(scene);
    final accent = sceneAccent(scene.kind);
    final hasCheck = views.any((v) => v.odds != null && !v.locked);
    return CallbackShortcuts(
      bindings: {
        for (var i = 0; i < views.length && i < 9; i++)
          SingleActivator(LogicalKeyboardKey(LogicalKeyboardKey.digit1.keyId + i)): () {
            // Never act on a scene hidden behind another panel.
            if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
            _choose(views[i]);
          },
      },
      child: GrabFocus(
        child: StoryFrame(
          accent: accent,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(scene.tag, style: T.label.copyWith(color: accent, fontSize: 12)),
            const SizedBox(height: Space.xs),
            Text(scene.title, style: T.h2),
            if (scene.speaker != null) ...[const SizedBox(height: Space.l), SpeakerRow(scene.speaker!)],
            const SizedBox(height: Space.l),
            for (final para in scene.body)
              Padding(padding: const EdgeInsets.only(bottom: Space.m), child: Text(e.render(para), style: T.bodyL)),
            const SizedBox(height: Space.s),
            const SectionLabel('What do you do?'),
            if (hasCheck)
              Padding(
                padding: const EdgeInsets.only(bottom: Space.s),
                child: Text('Pick who attempts a check with the name under its odds. Success builds that person\'s trust.',
                    style: T.bodyS.copyWith(fontSize: 12)),
              ),
            for (var i = 0; i < views.length; i++)
              _OptionCard(
                index: i + 1,
                view: views[i],
                engine: e,
                performer: _picked[views[i].option.id],
                onPick: (id) => setState(() => _picked[views[i].option.id] = id),
                onTap: () => _choose(views[i]),
              ),
          ]),
        ),
      ),
    );
  }
}

class _OptionCard extends StatefulWidget {
  final int index;
  final OptionView view;
  final GameEngine engine;
  final String? performer;
  final ValueChanged<String> onPick;
  final VoidCallback onTap;
  const _OptionCard({
    required this.index,
    required this.view,
    required this.engine,
    required this.performer,
    required this.onPick,
    required this.onTap,
  });

  @override
  State<_OptionCard> createState() => _OptionCardState();
}

class _OptionCardState extends State<_OptionCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final v = widget.view;
    final o = v.option;
    final ac = approachColor(o.approach);
    final locked = v.locked;
    final e = widget.engine;
    final odds = v.odds == null ? null : (widget.performer == null ? v.odds! : e.oddsFor(o.check!, widget.performer!));
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.s),
      child: MouseRegion(
        cursor: locked ? SystemMouseCursors.forbidden : SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          onTap: locked ? null : widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            padding: const EdgeInsets.all(Space.m),
            decoration: BoxDecoration(
              color: locked ? C.bgRaised : (_hover ? C.panelHi : C.bgRaised),
              borderRadius: BorderRadius.circular(Space.radius),
              border: Border.all(color: locked ? C.border : (_hover ? ac : C.borderHi)),
            ),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(border: Border.all(color: locked ? C.border : C.borderHi), borderRadius: BorderRadius.circular(4)),
                child: Text('${widget.index}', style: T.numM.copyWith(fontSize: 13, color: locked ? C.textFaint : C.textDim)),
              ),
              const SizedBox(width: Space.m),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    TagChip(o.approach.label, color: locked ? C.textFaint : ac),
                    if (odds != null) ...[
                      const SizedBox(width: Space.s),
                      TagChip('${o.check!.skill.label} check', color: locked ? C.textFaint : C.textDim, icon: Icons.casino_outlined),
                    ],
                  ]),
                  const SizedBox(height: 6),
                  Text(o.label, style: T.bodyM.copyWith(fontWeight: FontWeight.w600, color: locked ? C.textFaint : C.text)),
                  const SizedBox(height: 2),
                  Text(o.hint, style: T.bodyS.copyWith(color: locked ? C.textFaint : C.textDim)),
                  if (locked && v.lockReason != null) ...[
                    const SizedBox(height: 6),
                    Row(children: [
                      const Icon(Icons.lock_outline, size: 14, color: C.amber),
                      const SizedBox(width: 5),
                      Expanded(child: Text(v.lockReason!, style: T.bodyS.copyWith(color: C.amber))),
                    ]),
                  ],
                ]),
              ),
              if (odds != null && !locked) ...[
                const SizedBox(width: Space.m),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Tooltip(
                    message: [
                      '${odds.by}: ${o.check!.skill.label} ${odds.skillValue} vs difficulty ${o.check!.difficulty}',
                      ...odds.modifiers,
                    ].join('\n'),
                    child: Text('${odds.chance}%', style: T.h2.copyWith(fontSize: 22, color: C.forValue(odds.chance / 100))),
                  ),
                  _PerformerPicker(check: o.check!, current: odds, engine: e, onPick: widget.onPick),
                ]),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}

/// The name under a check's odds; opens a list of everyone who could attempt it.
class _PerformerPicker extends StatelessWidget {
  final Check check;
  final CheckOdds current;
  final GameEngine engine;
  final ValueChanged<String> onPick;
  const _PerformerPicker({required this.check, required this.current, required this.engine, required this.onPick});

  @override
  Widget build(BuildContext context) {
    final options = engine.candidates(check);
    return PopupMenuButton<String>(
      tooltip: 'Choose who attempts this',
      color: C.panelHi,
      position: PopupMenuPosition.under,
      onSelected: onPick,
      itemBuilder: (_) => [
        for (final c in options)
          PopupMenuItem<String>(
            value: c.performerId,
            height: 52,
            child: SizedBox(
              width: 250,
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    Text(c.by,
                        style: T.bodyM.copyWith(
                            letterSpacing: 0, fontWeight: c.performerId == current.performerId ? FontWeight.w700 : FontWeight.w500)),
                    const SizedBox(height: 2),
                    Text(_note(c), style: T.bodyS.copyWith(fontSize: 12, letterSpacing: 0)),
                  ]),
                ),
                if (c.performerId == current.performerId) const Padding(padding: EdgeInsets.only(right: 6), child: Icon(Icons.check, size: 16, color: C.cyan)),
                Text('${c.chance}%', style: T.numM.copyWith(letterSpacing: 0, color: C.forValue(c.chance / 100))),
              ]),
            ),
          ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(current.by, style: T.bodyS.copyWith(fontSize: 12, color: C.cyan)),
          const Icon(Icons.arrow_drop_down, size: 16, color: C.cyan),
        ]),
      ),
    );
  }

  String _note(CheckOdds c) {
    if (c.performerId == GameEngine.commander) return 'Commander · ${check.skill.label} ${c.skillValue}';
    final m = engine.gs.crewById(c.performerId)!;
    return '${m.trustLabel}${m.injured ? ' · injured' : ''} · ${check.skill.label} ${c.skillValue}';
  }
}

// ─── Outcome ─────────────────────────────────────────────────────────────────

class ResultView extends StatelessWidget {
  final Resolution result;
  final VoidCallback onContinue;
  const ResultView({super.key, required this.result, required this.onContinue});

  @override
  Widget build(BuildContext context) {
    final ck = result.check;
    final accent = ck == null ? C.cyan : (ck.passed ? C.green : C.red);
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.enter): onContinue,
        const SingleActivator(LogicalKeyboardKey.space): onContinue,
      },
      child: GrabFocus(
        child: StoryFrame(
          accent: accent,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(result.sceneTitle, style: T.label.copyWith(fontSize: 12)),
            const SizedBox(height: Space.xs),
            Text(result.choice, style: T.h3.copyWith(color: C.textDim, fontWeight: FontWeight.w500)),
            if (ck != null) ...[
              const SizedBox(height: Space.m),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: Space.m, vertical: Space.s),
                decoration: BoxDecoration(
                  color: accent.withAlpha(25),
                  border: Border.all(color: accent.withAlpha(120)),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Row(children: [
                  Icon(ck.passed ? Icons.check_circle_outline : Icons.cancel_outlined, color: accent, size: 20),
                  const SizedBox(width: Space.s),
                  Text(ck.passed ? 'SUCCESS' : 'FAILURE', style: T.h3.copyWith(color: accent)),
                  const SizedBox(width: Space.m),
                  Expanded(
                    child: Text('${ck.skill.label} check by ${ck.by}: ${ck.chance}% chance', style: T.bodyS),
                  ),
                ]),
              ),
            ],
            const SizedBox(height: Space.l),
            Text(result.text!, style: T.bodyL),
            if (ChangeChips.merge(result.changes).isNotEmpty) ...[
              const SizedBox(height: Space.l),
              const SectionLabel('Consequences'),
              ChangeChips(result.changes),
            ],
            if (result.reactions.isNotEmpty) ...[
              const SizedBox(height: Space.l),
              const SectionLabel('Crew reactions'),
              for (final r in result.reactions)
                Padding(
                  padding: const EdgeInsets.only(bottom: Space.s),
                  child: Row(children: [
                    CrewAvatar(r.crewId, size: 28),
                    const SizedBox(width: Space.s),
                    Expanded(
                      child: Text.rich(TextSpan(children: [
                        TextSpan(text: '${r.name} ', style: T.bodyM.copyWith(fontWeight: FontWeight.w600)),
                        TextSpan(text: r.line, style: T.bodyM.copyWith(color: C.textDim)),
                      ])),
                    ),
                    Text('Trust ${r.trust > 0 ? '+' : '−'}${r.trust.abs()}',
                        style: T.numS.copyWith(color: r.trust > 0 ? C.green : C.red)),
                  ]),
                ),
            ],
            const SizedBox(height: Space.xl),
            Align(alignment: Alignment.centerRight, child: Btn('Continue', kind: BtnKind.primary, onPressed: onContinue, shortcut: '↵')),
          ]),
        ),
      ),
    );
  }
}

// ─── Jump report ─────────────────────────────────────────────────────────────

class TravelReportView extends StatelessWidget {
  final TravelReport report;
  final VoidCallback onContinue;
  const TravelReportView({super.key, required this.report, required this.onContinue});

  @override
  Widget build(BuildContext context) {
    final to = kSystemById[report.to]!;
    final from = kSystemById[report.from]!;
    final warnings = report.notices.where((n) => n.kind == NoticeKind.warning).toList();
    final ctl = GameScope.read(context);
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.enter): onContinue,
        const SingleActivator(LogicalKeyboardKey.space): onContinue,
      },
      child: GrabFocus(
        child: StoryFrame(
          maxWidth: 620,
          accent: warnings.isNotEmpty ? C.red : C.cyan,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('JUMP COMPLETE · DAY ${ctl.gs.day}', style: T.label.copyWith(color: C.cyan, fontSize: 12)),
            const SizedBox(height: Space.xs),
            Text(to.name, style: T.h2),
            Text('${to.subtitle} · from ${from.name}', style: T.bodyS),
            const SizedBox(height: Space.l),
            for (final t in report.transit) ...[
              Panel(
                accent: t.avoided ? C.green : (t.event.hazard ? C.red : C.green),
                padding: const EdgeInsets.all(Space.m),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: Text(t.event.title, style: T.h3.copyWith(fontSize: 16))),
                    TagChip(t.avoided ? 'Avoided' : (t.event.hazard ? 'Hazard' : 'Find'),
                        color: t.avoided ? C.green : (t.event.hazard ? C.red : C.green)),
                  ]),
                  const SizedBox(height: 4),
                  Text(t.avoided ? t.event.avoidedText ?? t.event.text : t.event.text, style: T.bodyS.copyWith(color: C.text)),
                  if (t.changes.isNotEmpty) ...[const SizedBox(height: Space.s), ChangeChips(t.changes)],
                ]),
              ),
              const SizedBox(height: Space.s),
            ],
            const SizedBox(height: Space.s),
            const SectionLabel('Voyage upkeep'),
            ChangeChips(report.changes),
            for (final w in warnings) ...[
              const SizedBox(height: Space.m),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Icon(Icons.warning_amber_rounded, color: C.red, size: 18),
                const SizedBox(width: Space.s),
                Expanded(child: Text(w.text, style: T.bodyS.copyWith(color: C.red))),
              ]),
            ],
            const SizedBox(height: Space.xl),
            Align(alignment: Alignment.centerRight, child: Btn('Continue', kind: BtnKind.primary, onPressed: onContinue, shortcut: '↵')),
          ]),
        ),
      ),
    );
  }
}

// ─── Hails ───────────────────────────────────────────────────────────────────

class HailView extends StatelessWidget {
  final List<DialogueLine> lines;
  final VoidCallback onContinue;
  const HailView({super.key, required this.lines, required this.onContinue});

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.enter): onContinue,
          const SingleActivator(LogicalKeyboardKey.space): onContinue,
        },
        child: GrabFocus(
          child: StoryFrame(
            maxWidth: 620,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('INCOMING HAIL', style: T.label.copyWith(color: C.cyan, fontSize: 12)),
              const SizedBox(height: Space.l),
              for (final l in lines) ...[
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  _avatarFor(l.speaker),
                  const SizedBox(width: Space.m),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(l.speaker, style: T.h3.copyWith(fontSize: 16)),
                      Text(l.role, style: T.bodyS.copyWith(fontSize: 12)),
                      const SizedBox(height: Space.xs),
                      Text('"${l.text}"', style: T.bodyM),
                    ]),
                  ),
                ]),
                const SizedBox(height: Space.l),
              ],
              Align(alignment: Alignment.centerRight, child: Btn('Continue', kind: BtnKind.primary, onPressed: onContinue, shortcut: '↵')),
            ]),
          ),
        ),
      );

  Widget _avatarFor(String speaker) {
    for (final c in kCrewDefs) {
      if (c.name == speaker) return CrewAvatar(c.id, size: 40);
    }
    return NpcAvatar(speaker, size: 40);
  }
}

// ─── Mission briefing ────────────────────────────────────────────────────────

class BriefingView extends StatelessWidget {
  final Mission mission;
  final VoidCallback? onAccept;
  const BriefingView({super.key, required this.mission, this.onAccept});

  @override
  Widget build(BuildContext context) {
    final b = mission.briefing;
    final main = mission.type == MissionType.main;
    Widget block(String label, String text) => Padding(
          padding: const EdgeInsets.only(bottom: Space.m),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SectionLabel(label),
            Text(text, style: T.bodyM),
          ]),
        );
    return ModalFrame(
      title: mission.title,
      subtitle: '${mission.type.label} · Given by ${mission.giver}',
      icon: main ? Icons.flag_outlined : Icons.assignment_outlined,
      maxWidth: 680,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Space.xl),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          block('Situation', b.situation),
          block('Objective', b.objective),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: block('Risks', b.risks)),
            const SizedBox(width: Space.l),
            Expanded(child: block('Resources', b.resources)),
          ]),
          if (b.crew.isNotEmpty) ...[
            const SectionLabel('Crew involved'),
            Wrap(spacing: Space.s, runSpacing: Space.s, children: [
              for (final id in b.crew)
                Row(mainAxisSize: MainAxisSize.min, children: [
                  CrewAvatar(id, size: 26),
                  const SizedBox(width: 6),
                  Text(kCrew[id]?.shortName ?? id, style: T.bodyS.copyWith(color: C.text)),
                  const SizedBox(width: Space.s),
                ]),
            ]),
            const SizedBox(height: Space.m),
          ],
          if (b.approaches.isNotEmpty) ...[
            const SectionLabel('Possible approaches'),
            for (final a in b.approaches)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Padding(padding: EdgeInsets.only(top: 8), child: Icon(Icons.circle, size: 5, color: C.cyan)),
                  const SizedBox(width: Space.s),
                  Expanded(child: Text(a, style: T.bodyM)),
                ]),
              ),
            const SizedBox(height: Space.m),
          ],
          if (mission.rewardText.isNotEmpty) block('Reward', mission.rewardText),
          if (onAccept != null)
            Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              Btn('Not now', kind: BtnKind.ghost, onPressed: () => Navigator.pop(context)),
              const SizedBox(width: Space.s),
              Btn('Accept mission', kind: BtnKind.primary, icon: Icons.check, onPressed: () {
                Navigator.pop(context);
                onAccept!();
              }),
            ]),
        ]),
      ),
    );
  }
}

// ─── Recap ───────────────────────────────────────────────────────────────────

class RecapView extends StatelessWidget {
  final List<String> lines;
  final VoidCallback onContinue;
  const RecapView({super.key, required this.lines, required this.onContinue});

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.enter): onContinue,
          const SingleActivator(LogicalKeyboardKey.space): onContinue,
        },
        child: GrabFocus(
          child: StoryFrame(
            maxWidth: 640,
            accent: C.amber,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('PREVIOUSLY', style: T.label.copyWith(color: C.amber, fontSize: 12)),
              const SizedBox(height: Space.xs),
              Text(lines.first, style: T.h2),
              const SizedBox(height: Space.m),
              Text(lines[1], style: T.bodyL),
              const SizedBox(height: Space.m),
              for (final l in lines.skip(2))
                Padding(
                  padding: const EdgeInsets.only(bottom: Space.s),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Icon(Icons.circle, size: 5, color: l.startsWith('Current objective') ? C.amber : C.textDim),
                    ),
                    const SizedBox(width: Space.s),
                    Expanded(
                      child: Text(l, style: l.startsWith('Current objective') ? T.bodyM.copyWith(fontWeight: FontWeight.w600) : T.bodyM.copyWith(color: C.textDim)),
                    ),
                  ]),
                ),
              const SizedBox(height: Space.l),
              Align(alignment: Alignment.centerRight, child: Btn('Resume command', kind: BtnKind.primary, onPressed: onContinue, shortcut: '↵')),
            ]),
          ),
        ),
      );
}
