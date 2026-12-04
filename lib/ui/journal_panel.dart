import 'package:flutter/material.dart';

import '../app/game_controller.dart';
import '../content/codex.dart';
import '../content/missions.dart';
import '../core/model.dart';
import '../core/rules.dart';
import '../services/save_service.dart';
import 'scene_view.dart';
import 'theme.dart';
import 'widgets.dart';

class JournalPanel extends StatefulWidget {
  final int initialTab;
  const JournalPanel({super.key, this.initialTab = 0});

  @override
  State<JournalPanel> createState() => _JournalPanelState();
}

class _JournalPanelState extends State<JournalPanel> {
  late int _tab = widget.initialTab;

  @override
  Widget build(BuildContext context) {
    final ctl = GameScope.of(context);
    return ModalFrame(
      title: 'Journal',
      subtitle: 'Day ${ctl.gs.day} · Chapter ${ctl.gs.chapter}: ${kChapters[ctl.gs.chapter - 1].title}',
      icon: Icons.menu_book_outlined,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        TabStrip(
          tabs: const ['Story', 'Missions', 'Decisions', 'Codex'],
          index: _tab,
          onChanged: (i) => setState(() => _tab = i),
        ),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Space.xl),
            child: switch (_tab) {
              0 => _StoryTab(ctl),
              1 => _MissionsTab(ctl),
              2 => _DecisionsTab(ctl),
              _ => _CodexTab(ctl),
            },
          ),
        ),
      ]),
    );
  }
}

class _StoryTab extends StatelessWidget {
  final GameController ctl;
  const _StoryTab(this.ctl);

  @override
  Widget build(BuildContext context) {
    final gs = ctl.gs;
    final ch = kChapters[gs.chapter - 1];
    final obj = ctl.engine.mainObjective;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('CHAPTER ${ch.number}', style: T.label.copyWith(color: C.amber)),
      Text(ch.title, style: T.h2),
      const SizedBox(height: Space.s),
      Text(ch.recap, style: T.bodyL),
      const SizedBox(height: Space.m),
      Panel(
        accent: C.amber,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SectionLabel('Chapter goal', color: C.amber),
          Text(ch.goal, style: T.bodyM),
          if (obj != null) ...[
            const SizedBox(height: Space.s),
            Text('Next step: ${obj.step.objective}', style: T.bodyM.copyWith(fontWeight: FontWeight.w600)),
            Text(obj.step.hint, style: T.bodyS),
          ],
        ]),
      ),
      const SizedBox(height: Space.xl),
      const SectionLabel('Ship\'s log'),
      for (final l in gs.log.reversed.take(80))
        Padding(
          padding: const EdgeInsets.only(bottom: Space.s),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(width: 64, child: Text('Day ${l.day}', style: T.numS)),
            Icon(_logIcon(l.kind), size: 15, color: _logColor(l.kind)),
            const SizedBox(width: Space.s),
            Expanded(child: Text(l.text, style: T.bodyS.copyWith(color: C.text))),
          ]),
        ),
    ]);
  }
}

IconData _logIcon(LogKind k) => switch (k) {
      LogKind.story => Icons.auto_stories_outlined,
      LogKind.mission => Icons.flag_outlined,
      LogKind.discovery => Icons.travel_explore,
      LogKind.crew => Icons.person_outline,
      LogKind.ship => Icons.rocket_outlined,
      LogKind.warning => Icons.warning_amber_rounded,
    };

Color _logColor(LogKind k) => switch (k) {
      LogKind.story => C.amber,
      LogKind.mission => C.cyan,
      LogKind.discovery => C.violet,
      LogKind.crew => C.green,
      LogKind.ship => C.textDim,
      LogKind.warning => C.red,
    };

class _MissionsTab extends StatelessWidget {
  final GameController ctl;
  const _MissionsTab(this.ctl);

  @override
  Widget build(BuildContext context) {
    final gs = ctl.gs;
    List<MapEntry<String, MissionProgress>> by(MissionStatus s) =>
        gs.missions.entries.where((e) => e.value.status == s && kMissions.containsKey(e.key)).toList();
    Widget group(String title, MissionStatus s, Color col) {
      final list = by(s);
      if (list.isEmpty) return const SizedBox.shrink();
      list.sort((a, b) {
        final am = kMissions[a.key]!.type == MissionType.main ? 0 : 1;
        final bm = kMissions[b.key]!.type == MissionType.main ? 0 : 1;
        return am - bm;
      });
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SectionLabel('$title (${list.length})', color: col),
        for (final e in list) _MissionCard(mission: kMissions[e.key]!, progress: e.value),
        const SizedBox(height: Space.l),
      ]);
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      group('Active', MissionStatus.active, C.cyan),
      group('Completed', MissionStatus.completed, C.green),
      group('Failed', MissionStatus.failed, C.red),
    ]);
  }
}

class _MissionCard extends StatelessWidget {
  final Mission mission;
  final MissionProgress progress;
  const _MissionCard({required this.mission, required this.progress});

  @override
  Widget build(BuildContext context) {
    final main = mission.type == MissionType.main;
    final active = progress.status == MissionStatus.active;
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.s),
      child: Panel(
        accent: main ? C.amber : C.violet,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(mission.title, style: T.h3)),
            TagChip(mission.type.label, color: main ? C.amber : C.violet),
            const SizedBox(width: Space.s),
            Btn('Briefing', dense: true, kind: BtnKind.ghost, onPressed: () => showPanel(context, (_) => BriefingView(mission: mission))),
          ]),
          const SizedBox(height: Space.s),
          for (var i = 0; i < mission.steps.length; i++)
            if (i <= progress.step || !active)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(
                    i < progress.step || progress.status == MissionStatus.completed
                        ? Icons.check_box_outlined
                        : (progress.status == MissionStatus.failed ? Icons.cancel_outlined : Icons.check_box_outline_blank),
                    size: 16,
                    color: i < progress.step || progress.status == MissionStatus.completed
                        ? C.green
                        : (progress.status == MissionStatus.failed ? C.red : C.cyan),
                  ),
                  const SizedBox(width: Space.s),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(mission.steps[i].objective, style: T.bodyM.copyWith(color: i < progress.step ? C.textDim : C.text)),
                      if (active && i == progress.step) Text(mission.steps[i].hint, style: T.bodyS),
                    ]),
                  ),
                ]),
              ),
          if (mission.rewardText.isNotEmpty) Text('Reward: ${mission.rewardText}', style: T.bodyS.copyWith(fontSize: 12)),
        ]),
      ),
    );
  }
}

class _DecisionsTab extends StatelessWidget {
  final GameController ctl;
  const _DecisionsTab(this.ctl);

  @override
  Widget build(BuildContext context) {
    final list = ctl.gs.decisions.reversed.toList();
    if (list.isEmpty) return Text('No decisions recorded yet.', style: T.bodyS);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Every decision you make is recorded here. Your crew remembers them too.', style: T.bodyS),
      const SizedBox(height: Space.l),
      for (final d in list)
        Padding(
          padding: const EdgeInsets.only(bottom: Space.m),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
              width: 70,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Day ${d.day}', style: T.numS),
                Text('Ch. ${d.chapter}', style: T.numS.copyWith(color: C.textFaint)),
              ]),
            ),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Flexible(child: Text(d.title, style: T.label.copyWith(fontSize: 12))),
                  if (d.checkPassed != null) ...[
                    const SizedBox(width: Space.s),
                    TagChip(d.checkPassed! ? 'Success' : 'Failure', color: d.checkPassed! ? C.green : C.red),
                  ],
                ]),
                Text(d.choice, style: T.bodyM.copyWith(fontWeight: FontWeight.w600)),
                Text(d.summary, style: T.bodyS),
              ]),
            ),
          ]),
        ),
    ]);
  }
}

class _CodexTab extends StatelessWidget {
  final GameController ctl;
  const _CodexTab(this.ctl);

  @override
  Widget build(BuildContext context) {
    final found = ctl.gs.discoveries;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('${found.length} of ${kDiscoveryDefs.length} discoveries logged. Scan systems and investigate anomalies to find more.', style: T.bodyS),
      const SizedBox(height: Space.l),
      for (final kind in DiscoveryKind.values) ...[
        if (kDiscoveryDefs.any((d) => d.kind == kind)) ...[
          SectionLabel(switch (kind) {
            DiscoveryKind.planet => 'Planets',
            DiscoveryKind.station => 'Stations',
            DiscoveryKind.species => 'Species',
            DiscoveryKind.artifact => 'Artifacts',
            DiscoveryKind.anomaly => 'Anomalies',
            DiscoveryKind.civilization => 'Civilizations',
          }),
          for (final d in kDiscoveryDefs.where((d) => d.kind == kind))
            Padding(
              padding: const EdgeInsets.only(bottom: Space.s),
              child: found.contains(d.id)
                  ? Panel(
                      accent: C.violet,
                      padding: const EdgeInsets.all(Space.m),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(d.name, style: T.h3.copyWith(fontSize: 16)),
                        const SizedBox(height: 2),
                        Text(d.text, style: T.bodyS.copyWith(color: C.text)),
                      ]),
                    )
                  : Panel(
                      padding: const EdgeInsets.all(Space.m),
                      child: Row(children: [
                        const Icon(Icons.help_outline, size: 16, color: C.textFaint),
                        const SizedBox(width: Space.s),
                        Text('Undiscovered', style: T.bodyS.copyWith(color: C.textFaint)),
                      ]),
                    ),
            ),
          const SizedBox(height: Space.m),
        ],
      ],
    ]);
  }
}

// ─── Settings ────────────────────────────────────────────────────────────────

class SettingsPanel extends StatelessWidget {
  final bool inGame;
  const SettingsPanel({super.key, this.inGame = false});

  @override
  Widget build(BuildContext context) {
    final ctl = GameScope.of(context);
    final s = ctl.settings;
    Widget slider(String label, double v, void Function(Settings, double) set) => Row(children: [
          SizedBox(width: 120, child: Text(label, style: T.bodyM)),
          Expanded(child: Slider(value: v, onChanged: s.muted ? null : (x) => ctl.updateSettings((st) => set(st, x)))),
          SizedBox(width: 44, child: Text('${(v * 100).round()}%', style: T.numS, textAlign: TextAlign.right)),
        ]);
    return ModalFrame(
      title: 'Settings',
      icon: Icons.tune,
      maxWidth: 560,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Space.xl),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SectionLabel('Audio'),
          slider('Master', s.master, (st, x) => st.master = x),
          slider('Ambient', s.music, (st, x) => st.music = x),
          slider('Effects', s.sfx, (st, x) => st.sfx = x),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('Mute all audio', style: T.bodyM),
            value: s.muted,
            onChanged: (v) => ctl.updateSettings((st) => st.muted = v),
          ),
          const SizedBox(height: Space.m),
          const SectionLabel('Accessibility'),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('Reduce motion', style: T.bodyM),
            subtitle: Text('Turns off the drifting starfield, pulsing markers and ship flight animation.', style: T.bodyS),
            value: s.reduceMotion,
            onChanged: (v) => ctl.updateSettings((st) => st.reduceMotion = v),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('Show bridge tutorial again', style: T.bodyM),
            value: !s.tutorialDone,
            onChanged: (v) => ctl.updateSettings((st) => st.tutorialDone = !v),
          ),
          const SizedBox(height: Space.m),
          const SectionLabel('Controls'),
          Text('J Journal · C Crew · S Ship · T Trade · Esc Close\n1–9 choose an option · Enter continue', style: T.bodyS),
          if (inGame) ...[
            const SizedBox(height: Space.xl),
            const SectionLabel('Campaign'),
            Text('The game saves automatically after every action.', style: T.bodyS),
            const SizedBox(height: Space.m),
            Wrap(spacing: Space.s, runSpacing: Space.s, children: [
              Btn('Save & quit to title', icon: Icons.logout, onPressed: () {
                Navigator.pop(context);
                ctl.quitToTitle();
              }),
              if (ctl.hasCheckpoint)
                Btn('Restart chapter', icon: Icons.restart_alt, kind: BtnKind.danger, onPressed: () async {
                  final nav = Navigator.of(context);
                  final ok = await confirm(context,
                      title: 'Restart chapter?',
                      body: 'You will return to the start of Chapter ${ctl.gs.chapter}. Progress since then will be lost.',
                      ok: 'Restart',
                      danger: true);
                  if (ok) {
                    nav.pop();
                    ctl.restartChapter();
                  }
                }),
            ]),
          ],
        ]),
      ),
    );
  }
}
