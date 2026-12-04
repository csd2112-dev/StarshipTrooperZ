import 'package:flutter/material.dart';

import '../app/game_controller.dart';
import '../services/audio_service.dart';
import '../ui/journal_panel.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

class TitleScreen extends StatelessWidget {
  const TitleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ctl = GameScope.of(context);
    final summary = ctl.saveSummary;
    final size = MediaQuery.sizeOf(context);
    return Scaffold(
      body: Stack(children: [
        Positioned.fill(child: Starfield(animate: !ctl.settings.reduceMotion)),
        Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Space.xl),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: size.width * 0.8 > 760 ? 760 : size.width * 0.8),
                child: Image.asset('assets/images/ship_hero.png', fit: BoxFit.contain),
              ),
              const SizedBox(height: Space.l),
              Text('STARSHIP TROOPERZ', style: T.h1.copyWith(fontSize: size.width < 600 ? 34 : 52, letterSpacing: 6), textAlign: TextAlign.center),
              const SizedBox(height: Space.s),
              Text('Five sectors. One sealed core. Every choice is yours.',
                  style: T.bodyL.copyWith(color: C.textDim), textAlign: TextAlign.center),
              const SizedBox(height: Space.xxl),
              SizedBox(
                width: 320,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  if (summary != null) ...[
                    Btn('Continue', kind: BtnKind.primary, icon: Icons.play_arrow, expand: true, onPressed: () {
                      ctl.audio.startMusic();
                      ctl.audio.play(Sfx.confirm);
                      ctl.continueGame();
                    }),
                    Padding(
                      padding: const EdgeInsets.only(top: 6, bottom: Space.m),
                      child: Text(summary, style: T.bodyS, textAlign: TextAlign.center),
                    ),
                  ],
                  Btn('New campaign', kind: summary == null ? BtnKind.primary : BtnKind.secondary, icon: Icons.add, expand: true, onPressed: () async {
                    ctl.audio.startMusic();
                    if (summary != null) {
                      final ok = await confirm(context,
                          title: 'Start a new campaign?',
                          body: 'Your current campaign ($summary) will be replaced once you begin.',
                          ok: 'Continue to setup');
                      if (!ok) return;
                    }
                    ctl.audio.play(Sfx.confirm);
                    ctl.go(Phase.creation);
                  }),
                  const SizedBox(height: Space.s),
                  Btn('Settings', kind: BtnKind.ghost, icon: Icons.tune, expand: true, onPressed: () {
                    ctl.audio.play(Sfx.tap);
                    showPanel(context, (_) => const SettingsPanel());
                  }),
                ]),
              ),
            ]),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: Space.m,
          child: Text('A narrative command RPG · v1.0', style: T.bodyS.copyWith(fontSize: 12, color: C.textFaint), textAlign: TextAlign.center),
        ),
      ]),
    );
  }
}
