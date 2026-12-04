import 'package:flutter/material.dart';

import 'app/brand.dart';
import 'app/game_controller.dart';
import 'screens/bridge_screen.dart';
import 'screens/ending_screen.dart';
import 'screens/intro_screen.dart';
import 'screens/new_game_screen.dart';
import 'screens/title_screen.dart';
import 'services/audio_service.dart';
import 'services/save_service.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SaveService? saves;
  try {
    saves = await SaveService.open();
  } catch (_) {
    saves = null; // Storage unavailable (e.g. private browsing): play without saving.
  }
  final settings = saves?.loadSettings() ?? Settings();
  final controller = GameController(saves: saves, audio: AudioService(settings), settings: settings);
  runApp(StarshipApp(controller: controller));
}

class StarshipApp extends StatelessWidget {
  final GameController controller;
  const StarshipApp({super.key, required this.controller});

  @override
  Widget build(BuildContext context) => GameScope(
        controller: controller,
        child: MaterialApp(
          title: kGameTitle,
          debugShowCheckedModeBanner: false,
          theme: buildTheme(),
          home: const _Root(),
        ),
      );
}

class _Root extends StatefulWidget {
  const _Root();

  @override
  State<_Root> createState() => _RootState();
}

class _RootState extends State<_Root> {
  Phase? _last;

  @override
  Widget build(BuildContext context) {
    final ctl = GameScope.of(context);
    if (_last != null && _last != ctl.phase) {
      // A phase change (ending, quit, restart) closes any open panel.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
      });
    }
    _last = ctl.phase;
    final screen = switch (ctl.phase) {
      Phase.title => const TitleScreen(),
      Phase.creation => const NewGameScreen(),
      Phase.intro => const IntroScreen(),
      Phase.bridge => const BridgeScreen(),
      Phase.ending => const EndingScreen(),
    };
    return AnimatedSwitcher(
      duration: Duration(milliseconds: ctl.settings.reduceMotion ? 0 : 350),
      child: KeyedSubtree(key: ValueKey(ctl.phase), child: screen),
    );
  }
}
