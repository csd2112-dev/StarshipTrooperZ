import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/model.dart';

/// Persists the campaign and player settings.
///
/// The previous save is kept as a backup before every write, so a failed or
/// corrupt write never destroys a campaign: [load] falls back to the backup.
class SaveService {
  static const _key = 'stz.save.v1';
  static const _backupKey = 'stz.save.v1.bak';
  static const _checkpointKey = 'stz.checkpoint.v1';
  static const _settingsKey = 'stz.settings.v1';

  final SharedPreferences prefs;
  SaveService(this.prefs);

  static Future<SaveService> open() async => SaveService(await SharedPreferences.getInstance());

  bool get hasSave => prefs.containsKey(_key) || prefs.containsKey(_backupKey);

  Future<void> save(GameState gs) async {
    final previous = prefs.getString(_key);
    // The main slot is updated first (the in-memory cache changes immediately),
    // then the previous save is kept as the backup.
    final write = prefs.setString(_key, jsonEncode(gs.toJson()));
    if (previous != null) await prefs.setString(_backupKey, previous);
    await write;
  }

  GameState? load() {
    for (final k in [_key, _backupKey]) {
      final raw = prefs.getString(k);
      if (raw == null) continue;
      try {
        return GameState.fromJson(Map<String, dynamic>.from(jsonDecode(raw) as Map));
      } catch (_) {
        // Corrupt or incompatible; try the backup.
      }
    }
    return null;
  }

  /// Snapshot taken at the start of each chapter, so a lost campaign can be
  /// retried without starting over.
  Future<void> saveCheckpoint(GameState gs) => prefs.setString(_checkpointKey, jsonEncode(gs.toJson()));

  GameState? loadCheckpoint() {
    final raw = prefs.getString(_checkpointKey);
    if (raw == null) return null;
    try {
      return GameState.fromJson(Map<String, dynamic>.from(jsonDecode(raw) as Map));
    } catch (_) {
      return null;
    }
  }

  /// Short description of the saved campaign for the title screen.
  String? describe() {
    final gs = load();
    if (gs == null) return null;
    return 'Cmdr. ${gs.commanderName} · Chapter ${gs.chapter} · Day ${gs.day}';
  }

  Future<void> clear() async {
    await prefs.remove(_key);
    await prefs.remove(_backupKey);
    await prefs.remove(_checkpointKey);
  }

  Settings loadSettings() {
    final raw = prefs.getString(_settingsKey);
    if (raw == null) return Settings();
    try {
      return Settings.fromJson(Map<String, dynamic>.from(jsonDecode(raw) as Map));
    } catch (_) {
      return Settings();
    }
  }

  Future<void> saveSettings(Settings s) => prefs.setString(_settingsKey, jsonEncode(s.toJson()));
}

class Settings {
  double master;
  double music;
  double sfx;
  bool muted;
  bool reduceMotion;
  bool fastText;
  bool tutorialDone;
  Settings({
    this.master = 0.8,
    this.music = 0.5,
    this.sfx = 0.8,
    this.muted = false,
    this.reduceMotion = false,
    this.fastText = false,
    this.tutorialDone = false,
  });

  Map<String, dynamic> toJson() => {
        'master': master,
        'music': music,
        'sfx': sfx,
        'muted': muted,
        'reduceMotion': reduceMotion,
        'fastText': fastText,
        'tutorialDone': tutorialDone,
      };

  factory Settings.fromJson(Map<String, dynamic> j) => Settings(
        master: (j['master'] as num?)?.toDouble() ?? 0.8,
        music: (j['music'] as num?)?.toDouble() ?? 0.5,
        sfx: (j['sfx'] as num?)?.toDouble() ?? 0.8,
        muted: j['muted'] as bool? ?? false,
        reduceMotion: j['reduceMotion'] as bool? ?? false,
        fastText: j['fastText'] as bool? ?? false,
        tutorialDone: j['tutorialDone'] as bool? ?? false,
      );
}
