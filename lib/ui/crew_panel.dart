import 'package:flutter/material.dart';

import '../app/game_controller.dart';
import '../content/crew.dart';
import '../content/story.dart';
import '../core/engine.dart';
import '../core/model.dart';
import '../core/rules.dart';
import 'theme.dart';
import 'widgets.dart';

class CrewPanel extends StatefulWidget {
  final String? initial;
  const CrewPanel({super.key, this.initial});

  @override
  State<CrewPanel> createState() => _CrewPanelState();
}

class _CrewPanelState extends State<CrewPanel> {
  late String _sel;
  final Map<String, String> _lastLine = {};

  @override
  void initState() {
    super.initState();
    _sel = widget.initial ?? '';
  }

  @override
  Widget build(BuildContext context) {
    final ctl = GameScope.of(context);
    final crew = ctl.gs.aliveCrew;
    if (!crew.any((c) => c.id == _sel)) _sel = crew.first.id;
    final narrow = MediaQuery.sizeOf(context).width < 760;
    final list = ListView(padding: const EdgeInsets.all(Space.s), children: [
      for (final c in crew) _CrewRow(member: c, selected: c.id == _sel, onTap: () => setState(() => _sel = c.id)),
    ]);
    return ModalFrame(
      title: 'Crew',
      subtitle: '${crew.length} aboard · average trust ${ctl.gs.avgLoyalty.round()} · tension ${ctl.gs.stat(Stat.tension)}',
      icon: Icons.groups_outlined,
      child: narrow
          ? Column(children: [
              SizedBox(height: 150, child: list),
              const Divider(height: 1),
              Expanded(child: _detail(ctl)),
            ])
          : Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              SizedBox(
                width: 270,
                child: DecoratedBox(
                  decoration: const BoxDecoration(border: Border(right: BorderSide(color: C.border))),
                  child: list,
                ),
              ),
              Expanded(child: _detail(ctl)),
            ]),
    );
  }

  Widget _detail(GameController ctl) {
    final m = ctl.gs.crewById(_sel)!;
    final d = kCrew[m.id]!;
    final canTalk = ctl.engine.canTalk(m.id);
    final memories = [
      for (final mem in m.memories.reversed)
        if (mem.contains(':'))
          ctl.gs.decisions.where((r) => '${r.sceneId}:${r.optionId}' == mem).firstOrNull,
    ].whereType<DecisionRecord>().take(4).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(Space.xl),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          CrewAvatar(m.id, size: 64, injured: m.injured),
          const SizedBox(width: Space.l),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(d.name, style: T.h2),
              Text('${d.role} · ${d.pronouns}', style: T.bodyS),
              const SizedBox(height: Space.xs),
              Wrap(spacing: 6, runSpacing: 4, children: [
                TagChip(d.status == CrewStatus.citizen ? 'Citizen' : 'Civilian', color: d.status == CrewStatus.citizen ? C.amber : C.cyan),
                TagChip(m.trustLabel, color: C.forValue(m.loyalty / 100)),
                if (m.injured) const TagChip('Injured', color: C.red, icon: Icons.healing),
              ]),
            ]),
          ),
          Btn(
            'Talk',
            icon: Icons.chat_bubble_outline,
            kind: BtnKind.primary,
            tooltip: canTalk ? 'Once per day: trust +3, stress −3.' : 'You have already spoken today. You can still listen, but it will not change anything.',
            onPressed: () {
              final r = ctl.talk(m.id);
              setState(() => _lastLine[m.id] = r.line);
            },
          ),
        ]),
        if (_lastLine[m.id] != null) ...[
          const SizedBox(height: Space.l),
          Panel(
            accent: crewColor(m.id),
            color: C.bgRaised,
            child: Text(_lastLine[m.id]!, style: T.bodyM.copyWith(fontStyle: FontStyle.italic)),
          ),
        ],
        const SizedBox(height: Space.xl),
        LayoutBuilder(builder: (context, box) {
          final two = box.maxWidth > 560;
          final state = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const SectionLabel('Condition'),
            Meter('Trust', m.loyalty, tooltip: 'Below 50, they will not follow you off the map. Average trust below ${GameEngine.mutinyTrust} means mutiny on the next jump.'),
            const SizedBox(height: Space.s),
            Meter('Morale', m.hope),
            const SizedBox(height: Space.s),
            Meter('Stress', m.fear, invert: true, tooltip: 'High crew stress raises ship-wide tension.'),
            const SizedBox(height: Space.s),
            Meter('Trauma', m.trauma, invert: true, tooltip: 'Reduced by a medic on duty and Trauma Kits.'),
          ]);
          final skills = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const SectionLabel('Skills'),
            for (final s in Skill.values) ...[
              Meter(s.label, m.skill(s), color: m.skill(s) >= 60 ? C.cyan : (m.skill(s) >= 40 ? C.textDim : C.textFaint)),
              const SizedBox(height: Space.s),
            ],
          ]);
          return two
              ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: state),
                  const SizedBox(width: Space.xl),
                  Expanded(child: skills),
                ])
              : Column(children: [state, const SizedBox(height: Space.l), skills]);
        }),
        const SizedBox(height: Space.l),
        SectionLabel('Station', trailing: Text('One crew member per station', style: T.bodyS.copyWith(fontSize: 12))),
        Wrap(spacing: Space.s, runSpacing: Space.s, children: [
          for (final duty in [...Duty.values, null])
            _DutyChip(
              duty: duty,
              selected: m.duty == duty,
              holder: duty == null ? null : ctl.gs.onDuty(duty),
              preferred: duty == d.preferredDuty,
              onTap: () => ctl.assignDuty(m.id, duty),
            ),
        ]),
        const SizedBox(height: Space.s),
        Text(
          m.duty == null
              ? 'Off duty. Resting crew provide no station bonus.'
              : '${m.duty!.label}: ${m.duty!.effect}${m.injured ? ' (No bonus while injured.)' : ''}',
          style: T.bodyS.copyWith(color: m.injured ? C.amber : C.textDim),
        ),
        const SizedBox(height: Space.xl),
        const SectionLabel('Profile'),
        Text(d.background, style: T.bodyM),
        const SizedBox(height: Space.s),
        Text(d.personality, style: T.bodyM.copyWith(color: C.textDim)),
        const SizedBox(height: Space.m),
        KV('Strengths', d.strengths),
        KV('Weaknesses', d.weaknesses),
        KV('Values', kCrewValues[m.id] ?? ''),
        if (kApproachAffinity[m.id] case final aff?) ...[
          KV('Approves of', [for (final e in aff.entries.where((e) => e.value > 0).toList()..sort((a, b) => b.value - a.value)) e.key.label].join(', ')),
          KV('Disapproves of', [for (final e in aff.entries.where((e) => e.value < 0).toList()..sort((a, b) => a.value - b.value)) e.key.label].join(', ')),
        ],
        if (m.loyalty >= GameEngine.devotedTrust) KV('Checks', '+5% when ${d.shortName} attempts one (devoted)'),
        if (m.loyalty < GameEngine.faithlessTrust) KV('Checks', '−10% when ${d.shortName} attempts one (lost faith)'),
        if (memories.isNotEmpty) ...[
          const SizedBox(height: Space.l),
          const SectionLabel('Remembers'),
          for (final r in memories)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text('Day ${r.day}: ${r.summary}', style: T.bodyS.copyWith(color: C.text)),
            ),
        ],
      ]),
    );
  }
}

class _CrewRow extends StatelessWidget {
  final CrewMember member;
  final bool selected;
  final VoidCallback onTap;
  const _CrewRow({required this.member, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final d = kCrew[member.id]!;
    return Material(
      color: selected ? C.panelHi : Colors.transparent,
      borderRadius: BorderRadius.circular(4),
      child: InkWell(
        borderRadius: BorderRadius.circular(4),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(Space.s),
          child: Row(children: [
            CrewAvatar(member.id, size: 36, injured: member.injured),
            const SizedBox(width: Space.m),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(d.shortName, style: T.bodyM.copyWith(fontWeight: FontWeight.w600)),
                Row(children: [
                  Icon(dutyIcon(member.duty), size: 13, color: C.textFaint),
                  const SizedBox(width: 4),
                  Text(member.duty?.label ?? 'Off duty', style: T.bodyS.copyWith(fontSize: 12)),
                ]),
              ]),
            ),
            Text('${member.loyalty}', style: T.numM.copyWith(color: C.forValue(member.loyalty / 100))),
          ]),
        ),
      ),
    );
  }
}

class _DutyChip extends StatelessWidget {
  final Duty? duty;
  final bool selected;
  final CrewMember? holder;
  final bool preferred;
  final VoidCallback onTap;
  const _DutyChip({required this.duty, required this.selected, required this.holder, required this.preferred, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final label = duty?.label ?? 'Off duty';
    final sub = selected
        ? 'Assigned'
        : holder != null
            ? 'Now: ${kCrew[holder!.id]!.shortName}'
            : (duty == null ? '' : 'Vacant');
    return Tooltip(
      message: duty == null ? 'Rest. No station bonus.' : '${duty!.effect}${preferred ? '\nTheir specialty.' : ''}',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: Space.m, vertical: Space.s),
          decoration: BoxDecoration(
            color: selected ? C.cyan.withAlpha(30) : C.bgRaised,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: selected ? C.cyan : C.border),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(dutyIcon(duty), size: 16, color: selected ? C.cyan : C.textDim),
            const SizedBox(width: 6),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text(label, style: T.bodyS.copyWith(color: selected ? C.cyan : C.text, fontWeight: FontWeight.w600)),
                if (preferred) ...[const SizedBox(width: 4), const Icon(Icons.star, size: 11, color: C.amber)],
              ]),
              if (sub.isNotEmpty) Text(sub, style: T.bodyS.copyWith(fontSize: 12, color: C.textFaint)),
            ]),
          ]),
        ),
      ),
    );
  }
}
