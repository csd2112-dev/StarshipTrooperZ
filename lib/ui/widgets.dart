// Shared UI components. Screens are composed from these so every panel,
// button and meter looks and behaves the same way.

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../content/crew.dart';
import '../core/model.dart';
import '../core/rules.dart';
import 'theme.dart';

// ─── Containers ──────────────────────────────────────────────────────────────

class Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final Color? accent;
  final Color? color;
  const Panel({super.key, required this.child, this.padding = const EdgeInsets.all(Space.l), this.accent, this.color});

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
          color: color ?? C.panel.withAlpha(235),
          borderRadius: BorderRadius.circular(Space.radius),
          border: Border.all(color: C.border),
        ),
        foregroundDecoration: accent == null
            ? null
            : BoxDecoration(
                borderRadius: BorderRadius.circular(Space.radius),
                border: Border(left: BorderSide(color: accent!, width: 3)),
              ),
        child: child,
      );
}

class SectionLabel extends StatelessWidget {
  final String text;
  final Color? color;
  final Widget? trailing;
  const SectionLabel(this.text, {super.key, this.color, this.trailing});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: Space.s),
        child: Row(children: [
          Expanded(child: Text(text.toUpperCase(), style: T.label.copyWith(color: color ?? C.textDim))),
          ?trailing,
        ]),
      );
}

class TagChip extends StatelessWidget {
  final String text;
  final Color color;
  final IconData? icon;
  const TagChip(this.text, {super.key, this.color = C.textDim, this.icon});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(
          color: color.withAlpha(28),
          borderRadius: BorderRadius.circular(3),
          border: Border.all(color: color.withAlpha(110)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 12, color: color), const SizedBox(width: 4)],
          Flexible(
            child: Text(
              text.toUpperCase(),
              overflow: TextOverflow.ellipsis,
              style: T.label.copyWith(fontSize: 12, color: color, letterSpacing: 1.1),
            ),
          ),
        ]),
      );
}

// ─── Buttons ─────────────────────────────────────────────────────────────────

enum BtnKind { primary, secondary, ghost, danger, story }

class Btn extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;
  final BtnKind kind;
  final IconData? icon;
  final String? tooltip;
  final bool dense;
  final bool expand;
  final String? shortcut;
  const Btn(
    this.label, {
    super.key,
    this.onPressed,
    this.kind = BtnKind.secondary,
    this.icon,
    this.tooltip,
    this.dense = false,
    this.expand = false,
    this.shortcut,
  });

  @override
  State<Btn> createState() => _BtnState();
}

class _BtnState extends State<Btn> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final base = switch (widget.kind) {
      BtnKind.primary => C.cyan,
      BtnKind.secondary => C.cyan,
      BtnKind.ghost => C.textDim,
      BtnKind.danger => C.red,
      BtnKind.story => C.amber,
    };
    final filled = widget.kind == BtnKind.primary || widget.kind == BtnKind.story;
    final fg = !enabled
        ? C.textFaint
        : filled
            ? C.bg
            : base;
    final bg = !enabled
        ? C.panelHi
        : filled
            ? (_hover ? Color.lerp(base, Colors.white, 0.18)! : base)
            : (_hover ? base.withAlpha(30) : Colors.transparent);
    final border = !enabled ? C.border : (widget.kind == BtnKind.ghost ? (_hover ? C.borderHi : Colors.transparent) : base.withAlpha(filled ? 255 : 150));

    Widget btn = MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.forbidden,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onPressed,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          padding: EdgeInsets.symmetric(horizontal: widget.dense ? 10 : 16, vertical: widget.dense ? 6 : 10),
          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(4), border: Border.all(color: border)),
          child: Row(
            mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (widget.icon != null) ...[Icon(widget.icon, size: widget.dense ? 15 : 17, color: fg), const SizedBox(width: 7)],
              Flexible(
                child: Text(
                  widget.label.toUpperCase(),
                  overflow: TextOverflow.ellipsis,
                  style: T.label.copyWith(color: fg, fontSize: widget.dense ? 13 : 14, fontWeight: FontWeight.w700),
                ),
              ),
              if (widget.shortcut != null) ...[
                const SizedBox(width: 8),
                Text(widget.shortcut!, style: T.numS.copyWith(color: fg.withAlpha(150), fontSize: 12)),
              ],
            ],
          ),
        ),
      ),
    );
    btn = Semantics(button: true, enabled: enabled, label: widget.label, child: btn);
    if (widget.tooltip != null) btn = Tooltip(message: widget.tooltip!, child: btn);
    return btn;
  }
}

class IconBtn extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final Color? color;
  final int badge;
  const IconBtn(this.icon, {super.key, required this.tooltip, this.onPressed, this.color, this.badge = 0});

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip,
        child: Stack(clipBehavior: Clip.none, children: [
          IconButton(
            onPressed: onPressed,
            icon: Icon(icon, color: color ?? C.textDim, size: 22),
            style: IconButton.styleFrom(
              hoverColor: C.cyan.withAlpha(25),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
            ),
          ),
          if (badge > 0)
            Positioned(
              right: 4,
              top: 4,
              child: Container(
                width: 9,
                height: 9,
                decoration: const BoxDecoration(color: C.amber, shape: BoxShape.circle),
              ),
            ),
        ]),
      );
}

// ─── Meters ──────────────────────────────────────────────────────────────────

class Meter extends StatelessWidget {
  final String label;
  final int value;
  final int max;
  final Color? color;
  final String? suffix;
  final bool invert; // high is bad (stress, tension)
  final String? tooltip;
  const Meter(this.label, this.value, {super.key, this.max = 100, this.color, this.suffix, this.invert = false, this.tooltip});

  @override
  Widget build(BuildContext context) {
    final f = (value / max).clamp(0.0, 1.0);
    final col = color ?? C.forValue(invert ? 1 - f : f);
    Widget w = Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      Row(children: [
        Expanded(child: Text(label, style: T.bodyS.copyWith(fontSize: 13), overflow: TextOverflow.ellipsis)),
        Text('$value${suffix ?? ''}', style: T.numM.copyWith(fontSize: 13, color: col)),
      ]),
      const SizedBox(height: 4),
      ClipRRect(
        borderRadius: BorderRadius.circular(2),
        child: Stack(children: [
          Container(height: 5, color: C.border),
          FractionallySizedBox(widthFactor: f, child: Container(height: 5, color: col)),
        ]),
      ),
    ]);
    if (tooltip != null) w = Tooltip(message: tooltip!, child: w);
    return w;
  }
}

// ─── Consequence chips ───────────────────────────────────────────────────────

class ChangeChips extends StatelessWidget {
  final List<Change> changes;
  const ChangeChips(this.changes, {super.key});

  /// Merges repeated numeric labels (e.g. two "Hull" changes) into one chip.
  static List<Change> merge(List<Change> changes) {
    final out = <Change>[];
    final idx = <String, int>{};
    for (final c in changes) {
      if (c.hidden) continue;
      final i = idx[c.label];
      if (c.delta == 0 || i == null) {
        if (c.delta != 0) idx[c.label] = out.length;
        out.add(c);
        continue;
      }
      final prev = out[i];
      final positiveIsGood = prev.good == (prev.delta > 0);
      final d = prev.delta + c.delta;
      out[i] = Change(c.label, d, good: positiveIsGood ? d > 0 : d < 0);
    }
    return out.where((c) => c.delta != 0 || !idx.containsKey(c.label)).toList();
  }

  @override
  Widget build(BuildContext context) {
    final list = merge(changes);
    if (list.isEmpty) return const SizedBox.shrink();
    return Wrap(spacing: 6, runSpacing: 6, children: [
      for (final c in list)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: (c.good ? C.green : C.red).withAlpha(22),
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: (c.good ? C.green : C.red).withAlpha(90)),
          ),
          child: Text(
            c.delta == 0
                ? c.label
                : c.label == 'Days'
                    ? '+${c.delta} day${c.delta == 1 ? '' : 's'}'
                    : '${c.label} ${c.delta > 0 ? '+' : '−'}${c.delta.abs()}',
            style: T.bodyS.copyWith(fontSize: 13, color: c.good ? C.green : C.red),
          ),
        ),
    ]);
  }
}

// ─── Crew ────────────────────────────────────────────────────────────────────

Color crewColor(String id) => switch (id) {
      'varro' => const Color(0xFFE07A5F),
      'yessa' => const Color(0xFF5BE49B),
      'drex' => const Color(0xFFF2B45A),
      'maren' => const Color(0xFF4FD1E8),
      'zhen' => const Color(0xFFA88BFA),
      'tomas' => const Color(0xFFE6A26B),
      'orvaine' => const Color(0xFF6FD6C2),
      'cassara' => const Color(0xFF7EA6F2),
      _ => C.textDim,
    };

IconData dutyIcon(Duty? d) => switch (d) {
      Duty.security => Icons.shield_outlined,
      Duty.navigation => Icons.navigation_outlined,
      Duty.medical => Icons.medical_services_outlined,
      Duty.engineering => Icons.build_outlined,
      Duty.science => Icons.science_outlined,
      null => Icons.bedtime_outlined,
    };

class CrewAvatar extends StatelessWidget {
  final String crewId;
  final double size;
  final bool injured;
  const CrewAvatar(this.crewId, {super.key, this.size = 40, this.injured = false});

  @override
  Widget build(BuildContext context) {
    final def = kCrew[crewId];
    final col = crewColor(crewId);
    final initials = def == null
        ? '?'
        : def.shortName.length >= 2
            ? def.shortName.substring(0, 2).toUpperCase()
            : def.shortName.toUpperCase();
    return Stack(clipBehavior: Clip.none, children: [
      Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [col.withAlpha(90), col.withAlpha(25)]),
          border: Border.all(color: col, width: 1.5),
        ),
        child: Text(initials, style: T.h3.copyWith(fontSize: size * 0.36, color: col, letterSpacing: 0.5)),
      ),
      if (injured)
        Positioned(
          right: -2,
          bottom: -2,
          child: Container(
            padding: const EdgeInsets.all(2),
            decoration: const BoxDecoration(color: C.red, shape: BoxShape.circle),
            child: Icon(Icons.healing, size: size * 0.28, color: C.bg),
          ),
        ),
    ]);
  }
}

/// NPC portrait: a hexagonal sigil in the faction's colour.
class NpcAvatar extends StatelessWidget {
  final String name;
  final double size;
  const NpcAvatar(this.name, {super.key, this.size = 40});

  Color get _col {
    if (name.contains('Shiral') || name.contains('Keth')) return const Color(0xFFE07A5F);
    if (name.contains('Ilune') || name.contains('Solune')) return const Color(0xFF6FD6C2);
    if (name.contains('Vale') || name.contains('Accord') || name.contains('Cress') || name.contains('Oslo')) return C.amber;
    return C.textDim;
  }

  @override
  Widget build(BuildContext context) {
    final parts = name.split(' ');
    final init = parts.last.isEmpty ? '?' : parts.last.substring(0, 1).toUpperCase();
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _HexPainter(_col),
        child: Center(child: Text(init, style: T.h3.copyWith(fontSize: size * 0.4, color: _col))),
      ),
    );
  }
}

class _HexPainter extends CustomPainter {
  final Color color;
  _HexPainter(this.color);
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final path = Path();
    for (var i = 0; i < 6; i++) {
      final a = pi / 6 + i * pi / 3;
      final p = c + Offset(cos(a), sin(a)) * r;
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color.withAlpha(40));
    canvas.drawPath(path, Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5);
  }

  @override
  bool shouldRepaint(_HexPainter old) => old.color != color;
}

// ─── Backdrop ────────────────────────────────────────────────────────────────

class _Star {
  final double x, y, size, opacity, speed;
  const _Star(this.x, this.y, this.size, this.opacity, this.speed);
}

final List<_Star> _stars = () {
  final r = Random(42);
  return List.generate(
    220,
    (_) => _Star(r.nextDouble(), r.nextDouble(), 0.4 + r.nextDouble() * 1.4, 0.2 + r.nextDouble() * 0.7, 0.01 + r.nextDouble() * 0.04),
  );
}();

/// Slow-drifting starfield with two soft nebula washes.
class Starfield extends StatefulWidget {
  final bool animate;
  const Starfield({super.key, this.animate = true});

  @override
  State<Starfield> createState() => _StarfieldState();
}

class _StarfieldState extends State<Starfield> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 120));

  @override
  void initState() {
    super.initState();
    if (widget.animate) _c.repeat();
  }

  @override
  void didUpdateWidget(Starfield old) {
    super.didUpdateWidget(old);
    if (widget.animate && !_c.isAnimating) _c.repeat();
    if (!widget.animate && _c.isAnimating) _c.stop();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, _) => CustomPaint(painter: _StarPainter(_c.value), size: Size.infinite),
        ),
      );
}

class _StarPainter extends CustomPainter {
  final double t;
  _StarPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = C.bg);
    void neb(Offset at, Color col, double r) => canvas.drawCircle(
          Offset(at.dx * size.width, at.dy * size.height),
          r,
          Paint()
            ..color = col
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 120),
        );
    neb(const Offset(0.2, 0.3), const Color(0x2216407A), size.shortestSide * 0.45);
    neb(const Offset(0.8, 0.75), const Color(0x1A4B2A7A), size.shortestSide * 0.4);
    final p = Paint();
    for (final s in _stars) {
      final x = (s.x + t * s.speed) % 1.0;
      p.color = Color.fromRGBO(215, 230, 255, s.opacity);
      canvas.drawCircle(Offset(x * size.width, s.y * size.height), s.size, p);
    }
  }

  @override
  bool shouldRepaint(_StarPainter old) => old.t != t;
}

// ─── Modal frame ─────────────────────────────────────────────────────────────

/// Standard frame for full panels (crew, ship, journal, trade, settings).
class ModalFrame extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget child;
  final double maxWidth;
  final double maxHeight;
  final IconData? icon;
  final List<Widget> actions;
  const ModalFrame({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.maxWidth = 980,
    this.maxHeight = 720,
    this.icon,
    this.actions = const [],
  });

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
        bindings: {const SingleActivator(LogicalKeyboardKey.escape): () => Navigator.of(context).maybePop()},
        child: Focus(autofocus: true, child: _frame(context)),
      );

  Widget _frame(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(Space.l),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth, maxHeight: maxHeight),
            child: Material(
              color: C.panel,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: const BorderSide(color: C.borderHi)),
              clipBehavior: Clip.antiAlias,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(Space.xl, Space.l, Space.s, Space.l),
                  decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: C.border)), color: C.bgRaised),
                  child: Row(children: [
                    if (icon != null) ...[Icon(icon, color: C.cyan, size: 22), const SizedBox(width: Space.m)],
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(title.toUpperCase(), style: T.h2.copyWith(fontSize: 22)),
                        if (subtitle != null) Text(subtitle!, style: T.bodyS),
                      ]),
                    ),
                    ...actions,
                    IconBtn(Icons.close, tooltip: 'Close (Esc)', onPressed: () => Navigator.of(context).maybePop()),
                  ]),
                ),
                Flexible(child: child),
              ]),
            ),
          ),
        ),
      );
}

Future<R?> showPanel<R>(BuildContext context, WidgetBuilder builder) => showGeneralDialog<R>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close',
      barrierColor: const Color(0xB3000000),
      transitionDuration: const Duration(milliseconds: 180),
      pageBuilder: (ctx, _, _) => builder(ctx),
      transitionBuilder: (_, a, _, child) => FadeTransition(
        opacity: a,
        child: ScaleTransition(scale: Tween(begin: 0.98, end: 1.0).animate(a), child: child),
      ),
    );

Future<bool> confirm(BuildContext context, {required String title, required String body, String ok = 'Confirm', bool danger = false}) async {
  final r = await showPanel<bool>(
    context,
    (ctx) => ModalFrame(
      title: title,
      maxWidth: 480,
      maxHeight: 320,
      child: Padding(
        padding: const EdgeInsets.all(Space.xl),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(body, style: T.bodyM),
          const SizedBox(height: Space.xl),
          Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            Btn('Cancel', kind: BtnKind.ghost, onPressed: () => Navigator.pop(ctx, false)),
            const SizedBox(width: Space.s),
            Btn(ok, kind: danger ? BtnKind.danger : BtnKind.primary, onPressed: () => Navigator.pop(ctx, true)),
          ]),
        ]),
      ),
    ),
  );
  return r ?? false;
}

class KV extends StatelessWidget {
  final String k;
  final String v;
  final Color? color;
  const KV(this.k, this.v, {super.key, this.color});
  @override
  Widget build(BuildContext context) {
    // Long prose values stack under their label instead of overflowing.
    if (v.length > 28) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(k, style: T.label.copyWith(fontSize: 12)),
          Text(v, style: T.bodyM.copyWith(color: color ?? C.text)),
        ]),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(children: [
        Expanded(child: Text(k, style: T.bodyS)),
        Flexible(child: Text(v, textAlign: TextAlign.right, style: T.numM.copyWith(fontSize: 13, color: color ?? C.text))),
      ]),
    );
  }
}

/// Underlined text tabs used inside panels.
class TabStrip extends StatelessWidget {
  final List<String> tabs;
  final int index;
  final ValueChanged<int> onChanged;
  const TabStrip({super.key, required this.tabs, required this.index, required this.onChanged});

  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: C.border))),
        padding: const EdgeInsets.symmetric(horizontal: Space.l),
        child: Row(children: [
          for (var i = 0; i < tabs.length; i++)
            MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: () => onChanged(i),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: Space.m, vertical: Space.m),
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(color: i == index ? C.cyan : Colors.transparent, width: 2)),
                  ),
                  child: Text(tabs[i].toUpperCase(), style: T.label.copyWith(color: i == index ? C.cyan : C.textDim, fontSize: 14)),
                ),
              ),
            ),
        ]),
      );
}

/// Takes keyboard focus when it appears, even if an ancestor already holds it.
/// (Plain `autofocus` is ignored once anything in the scope is focused, which
/// left story overlays deaf to Enter/number keys on the bridge.)
class GrabFocus extends StatefulWidget {
  final Widget child;
  const GrabFocus({super.key, required this.child});

  @override
  State<GrabFocus> createState() => _GrabFocusState();
}

class _GrabFocusState extends State<GrabFocus> {
  final _node = FocusNode(debugLabel: 'overlay');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && (ModalRoute.of(context)?.isCurrent ?? true)) _node.requestFocus();
    });
  }

  @override
  void dispose() {
    _node.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Focus(focusNode: _node, autofocus: true, child: widget.child);
}
