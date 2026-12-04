// One screen of setup: name, background, difficulty. Crew and duties are
// pre-assigned sensibly; players change them later from the Crew panel.

import 'package:flutter/material.dart';

import '../app/game_controller.dart';
import '../core/model.dart';
import '../services/audio_service.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

class NewGameScreen extends StatefulWidget {
  const NewGameScreen({super.key});

  @override
  State<NewGameScreen> createState() => _NewGameScreenState();
}

class _NewGameScreenState extends State<NewGameScreen> {
  final _name = TextEditingController();
  Background _bg = Background.civicOfficer;
  Departure _dep = Departure.vektaraStation;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _begin() {
    final ctl = GameScope.read(context);
    ctl.audio.play(Sfx.confirm);
    ctl.saves?.clear();
    ctl.newGame(name: _name.text, background: _bg, departure: _dep);
  }

  @override
  Widget build(BuildContext context) {
    final ctl = GameScope.of(context);
    final wide = MediaQuery.sizeOf(context).width > 900;
    return Scaffold(
      body: Stack(children: [
        Positioned.fill(child: Starfield(animate: !ctl.settings.reduceMotion)),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1080),
            child: ListView(padding: const EdgeInsets.all(Space.xl), children: [
              Row(children: [
                IconBtn(Icons.arrow_back, tooltip: 'Back to title', onPressed: () => ctl.go(Phase.title)),
                const SizedBox(width: Space.s),
                Text('NEW CAMPAIGN', style: T.h1.copyWith(fontSize: 30)),
              ]),
              const SizedBox(height: Space.xl),
              const SectionLabel('1 · Your name'),
              SizedBox(
                width: 380,
                child: TextField(
                  controller: _name,
                  maxLength: 20,
                  style: T.bodyL,
                  decoration: const InputDecoration(hintText: 'Hale', labelText: 'Commander', counterText: ''),
                  onSubmitted: (_) => _begin(),
                ),
              ),
              const SizedBox(height: Space.xl),
              const SectionLabel('2 · Background: how you earned this command'),
              GridView.count(
                crossAxisCount: wide ? 4 : 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: Space.m,
                crossAxisSpacing: Space.m,
                childAspectRatio: wide ? 0.95 : 1.15,
                children: [
                  for (final b in Background.values)
                    _ChoiceCard(
                      title: b.label,
                      body: b.description,
                      bullets: b.perks,
                      selected: _bg == b,
                      onTap: () => setState(() {
                        _bg = b;
                        ctl.audio.play(Sfx.tap);
                      }),
                    ),
                ],
              ),
              const SizedBox(height: Space.xl),
              const SectionLabel('3 · Departure: this sets the difficulty'),
              GridView.count(
                crossAxisCount: wide ? 3 : 1,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: Space.m,
                crossAxisSpacing: Space.m,
                childAspectRatio: wide ? 1.45 : 2.6,
                children: [
                  for (final d in Departure.values)
                    _ChoiceCard(
                      title: d.label,
                      tag: d.difficulty,
                      tagColor: switch (d) {
                        Departure.vektaraStation => C.green,
                        Departure.kavethTransit => C.amber,
                        Departure.dustholdOutpost => C.red,
                      },
                      body: d.description,
                      bullets: d.conditions,
                      selected: _dep == d,
                      onTap: () => setState(() {
                        _dep = d;
                        ctl.audio.play(Sfx.tap);
                      }),
                    ),
                ],
              ),
              const SizedBox(height: Space.xl),
              Row(children: [
                Expanded(
                  child: Text(
                    'Your crew of five reports aboard with stations already assigned. You can reassign them any time from the Crew panel.',
                    style: T.bodyS,
                  ),
                ),
                const SizedBox(width: Space.l),
                Btn('Begin', kind: BtnKind.primary, icon: Icons.rocket_launch, onPressed: _begin),
              ]),
              const SizedBox(height: Space.xl),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _ChoiceCard extends StatelessWidget {
  final String title;
  final String body;
  final List<String> bullets;
  final bool selected;
  final VoidCallback onTap;
  final String? tag;
  final Color tagColor;
  const _ChoiceCard({
    required this.title,
    required this.body,
    required this.bullets,
    required this.selected,
    required this.onTap,
    this.tag,
    this.tagColor = C.cyan,
  });

  @override
  Widget build(BuildContext context) => Semantics(
        selected: selected,
        button: true,
        label: title,
        child: Material(
          color: selected ? C.panelHi : C.panel.withAlpha(230),
          borderRadius: BorderRadius.circular(Space.radius),
          child: InkWell(
            borderRadius: BorderRadius.circular(Space.radius),
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.all(Space.l),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(Space.radius),
                border: Border.all(color: selected ? C.cyan : C.border, width: selected ? 2 : 1),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text(title, style: T.h3.copyWith(color: selected ? C.cyan : C.text))),
                  if (tag != null) TagChip(tag!, color: tagColor),
                  if (selected) ...[const SizedBox(width: 6), const Icon(Icons.check_circle, color: C.cyan, size: 18)],
                ]),
                const SizedBox(height: Space.s),
                Expanded(child: Text(body, style: T.bodyS, overflow: TextOverflow.fade)),
                const SizedBox(height: Space.s),
                Wrap(spacing: 6, runSpacing: 6, children: [for (final b in bullets) TagChip(b, color: selected ? C.cyan : C.textDim)]),
              ]),
            ),
          ),
        ),
      );
}
