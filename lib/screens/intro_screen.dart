import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/game_controller.dart';
import '../content/codex.dart';
import '../services/audio_service.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

/// Four short story beats, then straight to the bridge. Always skippable.
class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key});

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen> {
  int _beat = 0;

  void _next() {
    final ctl = GameScope.read(context);
    ctl.audio.startMusic();
    if (_beat >= kIntroBeats.length - 1) {
      ctl.audio.play(Sfx.confirm);
      ctl.go(Phase.bridge);
    } else {
      ctl.audio.play(Sfx.tap);
      setState(() => _beat++);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctl = GameScope.of(context);
    final text = kIntroBeats[_beat].replaceAll('{name}', ctl.gs.commanderName);
    final last = _beat == kIntroBeats.length - 1;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.enter): _next,
        const SingleActivator(LogicalKeyboardKey.space): _next,
        const SingleActivator(LogicalKeyboardKey.escape): () => ctl.go(Phase.bridge),
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          body: Stack(children: [
            Positioned.fill(child: Starfield(animate: !ctl.settings.reduceMotion)),
            Positioned(
              right: -80,
              bottom: 60,
              child: Opacity(opacity: 0.35, child: Image.asset('assets/images/ship_side.png', width: 760)),
            ),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: Padding(
                  padding: const EdgeInsets.all(Space.xl),
                  child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${_beat + 1} / ${kIntroBeats.length}', style: T.numS),
                    const SizedBox(height: Space.m),
                    AnimatedSwitcher(
                      duration: Duration(milliseconds: ctl.settings.reduceMotion ? 0 : 450),
                      child: Text(text, key: ValueKey(_beat), style: T.bodyL.copyWith(fontSize: 21, height: 1.6)),
                    ),
                    const SizedBox(height: Space.xxl),
                    Row(children: [
                      Btn(last ? 'Take command' : 'Next', kind: BtnKind.primary, onPressed: _next, shortcut: '↵'),
                      const SizedBox(width: Space.m),
                      if (!last) Btn('Skip intro', kind: BtnKind.ghost, onPressed: () => ctl.go(Phase.bridge)),
                    ]),
                  ]),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
