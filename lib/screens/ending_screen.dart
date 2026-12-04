import 'package:flutter/material.dart';

import '../app/game_controller.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

class EndingScreen extends StatelessWidget {
  const EndingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ctl = GameScope.of(context);
    final rep = ctl.engine.endingReport();
    final col = rep.victory ? C.amber : C.red;
    return Scaffold(
      body: Stack(children: [
        Positioned.fill(child: Starfield(animate: !ctl.settings.reduceMotion)),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: ListView(shrinkWrap: true, padding: const EdgeInsets.all(Space.xl), children: [
              Text(rep.victory ? 'CAMPAIGN COMPLETE' : 'CAMPAIGN LOST', style: T.label.copyWith(color: col)),
              const SizedBox(height: Space.s),
              Text(rep.ending.title, style: T.h1.copyWith(fontSize: 46, color: col)),
              Text(rep.ending.subtitle, style: T.h3.copyWith(color: C.textDim)),
              const SizedBox(height: Space.l),
              Text(rep.ending.body, style: T.bodyL),
              if (ctl.gs.lossReason != null && !rep.victory) ...[
                const SizedBox(height: Space.s),
                Text(ctl.gs.lossReason!, style: T.bodyS.copyWith(color: C.red)),
              ],
              if (rep.epilogues.isNotEmpty) ...[
                const SizedBox(height: Space.xl),
                const SectionLabel('What became of the crew'),
                for (final l in rep.epilogues)
                  Padding(
                    padding: const EdgeInsets.only(bottom: Space.m),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      CrewAvatar(l.crewId, size: 36),
                      const SizedBox(width: Space.m),
                      Expanded(child: Text(l.text, style: T.bodyM)),
                    ]),
                  ),
              ],
              const SizedBox(height: Space.xl),
              Panel(
                child: Wrap(spacing: Space.xxl, runSpacing: Space.m, children: [
                  for (final e in rep.stats.entries)
                    Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                      Text(e.key.toUpperCase(), style: T.label.copyWith(fontSize: 12)),
                      Text(e.value, style: T.numM.copyWith(fontSize: 16)),
                    ]),
                ]),
              ),
              const SizedBox(height: Space.xl),
              Wrap(spacing: Space.m, runSpacing: Space.m, children: [
                if (!rep.victory && ctl.hasCheckpoint)
                  Btn('Retry chapter ${ctl.saves?.loadCheckpoint()?.chapter ?? ''}', kind: BtnKind.primary, icon: Icons.restart_alt, onPressed: ctl.restartChapter),
                Btn('New campaign', kind: rep.victory ? BtnKind.primary : BtnKind.secondary, icon: Icons.add, onPressed: () => ctl.go(Phase.creation)),
                Btn('Title screen', kind: BtnKind.ghost, onPressed: () => ctl.go(Phase.title)),
              ]),
            ]),
          ),
        ),
      ]),
    );
  }
}
