// The navigation chart: fog of war, jump lanes, objective markers and the ship.

import 'dart:math';

import 'package:flutter/material.dart';

import '../app/game_controller.dart';
import '../content/galaxy.dart';
import '../core/engine.dart';
import '../core/model.dart';
import '../core/rules.dart';
import 'theme.dart';

Color systemColor(SystemType t) => switch (t) {
      SystemType.station => C.cyan,
      SystemType.planet => C.green,
      SystemType.debris => const Color(0xFFB0A48A),
      SystemType.nebula => C.violet,
      SystemType.jumpgate => C.amber,
      SystemType.anomaly => C.violet,
    };

class StarMap extends StatefulWidget {
  const StarMap({super.key});

  @override
  State<StarMap> createState() => _StarMapState();
}

class _StarMapState extends State<StarMap> with TickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200));
  late final AnimationController _fly = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));
  String? _shownLocation;
  String? _from;
  String? _hover;
  double _heading = 0;
  bool _pendingFly = false;

  static const _padX = 64.0;
  static const _padY = 64.0;

  @override
  void dispose() {
    _pulse.dispose();
    _fly.dispose();
    super.dispose();
  }

  Offset _pos(StarSystemDef s, Size size) =>
      Offset(_padX + s.x * (size.width - 2 * _padX), _padY + s.y * (size.height - 2 * _padY));

  String? _hit(Offset p, Size size, GameEngine e) {
    String? best;
    var bestD = 30.0;
    for (final s in kSystems) {
      if (e.visibility(s.id) == MapVisibility.hidden) continue;
      final d = (_pos(s, size) - p).distance;
      if (d < bestD) {
        bestD = d;
        best = s.id;
      }
    }
    return best;
  }

  @override
  Widget build(BuildContext context) {
    final ctl = GameScope.of(context);
    final e = ctl.engine;
    final reduce = ctl.settings.reduceMotion;
    if (reduce == _pulse.isAnimating) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        reduce ? _pulse.stop() : _pulse.repeat();
      });
    }

    // Animate the ship when the location changes.
    if (_shownLocation != e.gs.location) {
      _from = _shownLocation;
      _shownLocation = e.gs.location;
      if (_from != null) {
        final a = kSystemById[_from]!;
        final b = kSystemById[e.gs.location]!;
        _heading = atan2(b.y - a.y, b.x - a.x);
        if (!reduce) {
          _pendingFly = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            _pendingFly = false;
            _fly.forward(from: 0);
          });
        }
      }
    }

    return LayoutBuilder(builder: (context, box) {
      final size = Size(box.maxWidth, box.maxHeight);
      final here = kSystemById[e.gs.location]!;
      final sel = ctl.selected == null ? null : kSystemById[ctl.selected];
      return MouseRegion(
        cursor: _hover != null ? SystemMouseCursors.click : SystemMouseCursors.basic,
        onHover: (ev) {
          final h = _hit(ev.localPosition, size, e);
          if (h != _hover) setState(() => _hover = h);
        },
        onExit: (_) => setState(() => _hover = null),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (ev) {
            final h = _hit(ev.localPosition, size, e);
            ctl.select(h == e.gs.location ? null : h);
          },
          child: AnimatedBuilder(
            animation: Listenable.merge([_pulse, _fly]),
            builder: (context, _) {
              final flying = _pendingFly || _fly.isAnimating;
              final t = _pendingFly ? 0.0 : Curves.easeInOutCubic.transform(_fly.value);
              final fromPos = _from == null || !flying ? _pos(here, size) : _pos(kSystemById[_from]!, size);
              final shipPos = Offset.lerp(fromPos, _pos(here, size), flying ? t : 1)!;
              var heading = _heading;
              if (sel != null && !flying) heading = atan2(sel.y - here.y, sel.x - here.x);
              return Stack(clipBehavior: Clip.none, children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _MapPainter(
                      engine: e,
                      selected: ctl.selected,
                      hover: _hover,
                      pulse: _pulse.value,
                      pos: (s) => _pos(s, size),
                    ),
                  ),
                ),
                Positioned(
                  left: shipPos.dx - 22,
                  top: shipPos.dy - 22,
                  child: IgnorePointer(
                    child: Transform.rotate(
                      angle: heading,
                      child: Image.asset('assets/images/ship_top.png', width: 44, height: 44, filterQuality: FilterQuality.medium),
                    ),
                  ),
                ),
                const Positioned(left: Space.m, bottom: Space.m, child: _Legend()),
              ]);
            },
          ),
        ),
      );
    });
  }
}

class _MapPainter extends CustomPainter {
  final GameEngine engine;
  final String? selected;
  final String? hover;
  final double pulse;
  final Offset Function(StarSystemDef) pos;
  _MapPainter({required this.engine, required this.selected, required this.hover, required this.pulse, required this.pos});

  GameState get gs => engine.gs;

  void _text(Canvas c, String s, Offset at, TextStyle style, {bool center = true}) {
    final tp = TextPainter(text: TextSpan(text: s, style: style), textDirection: TextDirection.ltr, textAlign: TextAlign.center)
      ..layout(maxWidth: 120);
    tp.paint(c, center ? at - Offset(tp.width / 2, 0) : at);
  }

  @override
  void paint(Canvas canvas, Size size) {
    // Sector bands
    const bounds = [0.0, 0.17, 0.385, 0.625, 0.84, 1.0];
    final bandPaint = Paint()
      ..color = C.border.withAlpha(120)
      ..strokeWidth = 1;
    double xAt(double f) => 64 + f * (size.width - 128);
    for (var i = 1; i < 5; i++) {
      final x = xAt(bounds[i]);
      for (var y = 0.0; y < size.height; y += 10) {
        canvas.drawLine(Offset(x, y), Offset(x, y + 4), bandPaint);
      }
    }
    for (var i = 0; i < 5; i++) {
      final mid = (xAt(bounds[i]) + xAt(bounds[i + 1])) / 2;
      final current = kSystemById[gs.location]!.sector == i + 1;
      _text(canvas, 'SECTOR ${i + 1}', Offset(mid, 14),
          T.label.copyWith(fontSize: 12, color: current ? C.cyan.withAlpha(200) : C.textFaint.withAlpha(160)));
    }

    // Lanes: known once either end has been visited.
    final drawn = <String>{};
    for (final s in kSystems) {
      for (final l in s.lanes) {
        final key = GameState.laneKey(s.id, l);
        if (!drawn.add(key)) continue;
        final va = engine.visibility(s.id), vb = engine.visibility(l);
        if (va == MapVisibility.hidden || vb == MapVisibility.hidden) continue;
        if (va != MapVisibility.visited && vb != MapVisibility.visited) continue;
        final a = pos(s), b = pos(kSystemById[l]!);
        final blocked = gs.blockedLanes.contains(key);
        final travelled = gs.travelledLanes.contains(key);
        final route = selected != null && ((s.id == gs.location && l == selected) || (l == gs.location && s.id == selected));
        final paint = Paint()
          ..strokeWidth = route ? 2.5 : (travelled ? 1.6 : 1.1)
          ..color = blocked
              ? C.red.withAlpha(150)
              : route
                  ? C.cyan
                  : travelled
                      ? C.cyan.withAlpha(90)
                      : C.borderHi;
        if (blocked || route) {
          _dashed(canvas, a, b, paint, dash: blocked ? 5 : 9, gap: blocked ? 5 : 5, phase: route ? pulse * 14 : 0);
        } else {
          canvas.drawLine(a, b, paint);
        }
      }
    }

    // Systems
    final markers = engine.objectiveMarkers;
    for (final s in kSystems) {
      final v = engine.visibility(s.id);
      if (v == MapVisibility.hidden) continue;
      final p = pos(s);
      final col = systemColor(s.type);
      final isHere = s.id == gs.location;
      final isSel = s.id == selected;
      final isHover = s.id == hover;

      if (v == MapVisibility.unknown) {
        canvas.drawCircle(p, 3.5, Paint()..color = C.textFaint.withAlpha(140));
        if (isHover || isSel) _text(canvas, 'Uncharted', p + const Offset(0, 12), T.bodyS.copyWith(fontSize: 12, color: C.textFaint));
      } else {
        final visited = v == MapVisibility.visited;
        if (visited) {
          canvas.drawCircle(p, 16, Paint()
            ..color = col.withAlpha(40)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));
          canvas.drawCircle(p, 8, Paint()..color = col);
          canvas.drawCircle(p, 3, Paint()..color = C.bg.withAlpha(160));
        } else {
          canvas.drawCircle(p, 7, Paint()..color = C.bg);
          canvas.drawCircle(p, 7, Paint()
            ..color = col.withAlpha(170)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5);
        }
        final nameStyle = T.label.copyWith(
          fontSize: 12,
          letterSpacing: 0.6,
          color: isHere || isSel ? C.text : (visited ? C.text.withAlpha(215) : C.textDim),
        );
        _text(canvas, s.name.toUpperCase(), p + const Offset(0, 16), nameStyle);
        if (isHere || isHover || isSel) {
          _text(canvas, s.subtitle, p + const Offset(0, 33), T.bodyS.copyWith(fontSize: 12, color: C.textFaint));
        }
      }

      if (isSel || isHover) {
        canvas.drawCircle(p, 15, Paint()
          ..color = (isSel ? C.cyan : C.textDim).withAlpha(isSel ? 230 : 120)
          ..style = PaintingStyle.stroke
          ..strokeWidth = isSel ? 2 : 1);
      }
      if (isHere) {
        final r = 18 + pulse * 14;
        canvas.drawCircle(p, r, Paint()
          ..color = C.cyan.withAlpha((120 * (1 - pulse)).round())
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5);
      }

      final m = markers[s.id];
      if (m != null) {
        final mc = m ? C.amber : C.violet;
        final top = p + Offset(0, -24 - sin(pulse * pi * 2) * 2);
        final path = Path()
          ..moveTo(top.dx, top.dy - 7)
          ..lineTo(top.dx + 6, top.dy)
          ..lineTo(top.dx, top.dy + 7)
          ..lineTo(top.dx - 6, top.dy)
          ..close();
        canvas.drawPath(path, Paint()..color = mc);
        canvas.drawPath(path, Paint()
          ..color = C.bg
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1);
      }
    }
  }

  void _dashed(Canvas c, Offset a, Offset b, Paint p, {double dash = 8, double gap = 5, double phase = 0}) {
    final total = (b - a).distance;
    final dir = (b - a) / total;
    var d = -(phase % (dash + gap));
    while (d < total) {
      final s = max(d, 0.0), e = min(d + dash, total);
      if (e > s) c.drawLine(a + dir * s, a + dir * e, p);
      d += dash + gap;
    }
  }

  @override
  bool shouldRepaint(_MapPainter old) => true;
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    Widget item(Widget mark, String text) => Padding(
          padding: const EdgeInsets.only(right: Space.l),
          child: Row(mainAxisSize: MainAxisSize.min, children: [mark, const SizedBox(width: 6), Text(text, style: T.bodyS.copyWith(fontSize: 12))]),
        );
    Widget dot(Color c, {bool hollow = false, double r = 5}) => Container(
          width: r * 2,
          height: r * 2,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: hollow ? null : c,
            border: hollow ? Border.all(color: c, width: 1.5) : null,
          ),
        );
    Widget diamond(Color c) => Transform.rotate(angle: pi / 4, child: Container(width: 8, height: 8, color: c));
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Space.m, vertical: Space.s),
      decoration: BoxDecoration(color: C.bg.withAlpha(200), borderRadius: BorderRadius.circular(4), border: Border.all(color: C.border)),
      child: Wrap(runSpacing: 4, children: [
        item(dot(C.cyan), 'Visited'),
        item(dot(C.textDim, hollow: true), 'Charted'),
        item(dot(C.textFaint, r: 3), 'Uncharted'),
        item(diamond(C.amber), 'Main objective'),
        item(diamond(C.violet), 'Side objective'),
      ]),
    );
  }
}
