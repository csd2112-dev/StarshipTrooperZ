import 'package:flutter/widgets.dart';

import '../core/engine.dart';
import '../core/model.dart';
import '../core/rules.dart';
import '../services/audio_service.dart';
import '../services/save_service.dart';

enum Phase { title, creation, intro, bridge, ending }

/// The single bridge between widgets and the game engine. Every action goes
/// through here so it is autosaved, voiced with a sound, and broadcast.
class GameController extends ChangeNotifier {
  final SaveService? saves;
  final AudioService audio;
  Settings settings;

  GameController({required this.saves, required this.audio, required this.settings});

  Phase phase = Phase.title;
  GameEngine? _engine;
  GameEngine get engine => _engine!;
  GameState get gs => _engine!.gs;
  bool get inGame => _engine != null;

  /// Notices waiting to be shown as toasts.
  final List<Notice> toasts = [];

  /// The system the player has selected on the map.
  String? selected;

  /// Show the "previously…" recap when the bridge next opens.
  bool pendingRecap = false;

  bool get hasSave => saves?.hasSave ?? false;
  String? get saveSummary => saves?.describe();
  bool get hasCheckpoint => saves?.loadCheckpoint() != null;

  // ── Phase changes ──

  void go(Phase p) {
    phase = p;
    notifyListeners();
  }

  void newGame({required String name, required Background background, required Departure departure}) {
    _engine = GameEngine(GameEngine.newGame(name: name, background: background, departure: departure));
    selected = null;
    toasts.clear();
    saves?.saveCheckpoint(gs);
    _save();
    go(Phase.intro);
  }

  bool continueGame() {
    final gs = saves?.load();
    if (gs == null) return false;
    _engine = GameEngine(gs);
    selected = null;
    toasts.clear();
    pendingRecap = !gs.isOver && gs.decisions.isNotEmpty;
    go(gs.isOver ? Phase.ending : Phase.bridge);
    return true;
  }

  bool restartChapter() {
    final gs = saves?.loadCheckpoint();
    if (gs == null) return false;
    _engine = GameEngine(gs);
    selected = null;
    toasts.clear();
    pendingRecap = true;
    _save();
    go(Phase.bridge);
    return true;
  }

  void quitToTitle() {
    _save();
    go(Phase.title);
  }

  // ── Actions ──

  void _after(ActionResult r, {Sfx? ok, Sfx? fail}) {
    if (!r.ok) {
      audio.play(fail ?? Sfx.back);
    } else if (ok != null) {
      audio.play(ok);
    }
    var chapterChanged = false;
    for (final n in r.notices) {
      toasts.add(n);
      if (n.kind == NoticeKind.chapter) chapterChanged = true;
      if (n.kind == NoticeKind.discovery) audio.play(Sfx.discovery);
      if (n.kind == NoticeKind.warning) audio.play(Sfx.alert);
    }
    if (chapterChanged) saves?.saveCheckpoint(gs);
    _save();
    if (gs.isOver) phase = Phase.ending;
    notifyListeners();
  }

  void _save() {
    if (_engine != null) saves?.save(gs);
  }

  TravelReport travel(String dest) {
    final r = engine.travel(dest);
    audio.play(Sfx.jump);
    selected = null;
    // The ending screen waits until the player has read the jump report.
    final over = gs.isOver;
    _after(r);
    if (over) phase = Phase.bridge;
    return r;
  }

  /// Called once the player dismisses the report of a fatal jump.
  void showEndingIfOver() {
    if (gs.isOver) go(Phase.ending);
  }

  Resolution resolve(String optionId, {String? performer}) {
    final r = engine.resolve(optionId, performer: performer);
    audio.play(r.check == null ? Sfx.decision : (r.check!.passed ? Sfx.success : Sfx.failure));
    final over = gs.isOver;
    _after(r);
    if (over) phase = Phase.bridge; // shown after the outcome is read
    return r;
  }

  ActionResult act(ActionResult Function(GameEngine e) f, {Sfx ok = Sfx.confirm}) {
    final r = f(engine);
    _after(r, ok: ok);
    return r;
  }

  TalkResult talk(String crewId) {
    final r = engine.talk(crewId);
    _after(r, ok: Sfx.tap);
    return r;
  }

  void assignDuty(String crewId, Duty? duty) {
    engine.assignDuty(crewId, duty);
    audio.play(Sfx.tap);
    _save();
    notifyListeners();
  }

  void select(String? systemId) {
    selected = systemId;
    if (systemId != null) audio.play(Sfx.tap);
    notifyListeners();
  }

  Notice? takeToast() {
    if (toasts.isEmpty) return null;
    final t = toasts.removeAt(0);
    return t;
  }

  void dismissToasts() {
    toasts.clear();
    notifyListeners();
  }

  List<DialogueLine> takeHails() {
    final h = engine.takeHails();
    if (h.isNotEmpty) _save();
    return h;
  }

  // ── Settings ──

  void updateSettings(void Function(Settings s) f) {
    f(settings);
    audio.apply(settings);
    saves?.saveSettings(settings);
    notifyListeners();
  }

  void touch() => notifyListeners();
}

/// Makes the controller available to the widget tree.
class GameScope extends InheritedNotifier<GameController> {
  const GameScope({super.key, required GameController controller, required super.child}) : super(notifier: controller);

  static GameController of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<GameScope>()!.notifier!;
  static GameController read(BuildContext context) => context.getInheritedWidgetOfExactType<GameScope>()!.notifier!;
}
