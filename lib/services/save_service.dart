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
  static const _settingsKey = 'stz.settings.v1';

  final SharedPreferences prefs;
  SaveService(this.prefs);

  static Future<SaveService> open() async => SaveService(await SharedPreferences.getInstance());

  bool get hasSave => prefs.containsKey(_key) || prefs.containsKey(_backupKey);

  Future<void> save(GameState gs) async {
    final current = prefs.getString(_key);
    if (current != null) await prefs.setString(_backupKey, current);
    await prefs.setString(_key, jsonEncode(gs.toJson()));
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

  /// Short description of the saved campaign for the title screen.
  String? describe() {
    final gs = load();
    if (gs == null) return null;
    return 'Cmdr. ${gs.commanderName} · Chapter ${gs.chapter} · Day ${gs.day}';
  }

  Future<void> clear() async {
    await prefs.remove(_key);
    await prefs.remove(_backupKey);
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
  Settings({
    this.master = 0.8,
    this.music = 0.5,
    this.sfx = 0.8,
    this.muted = false,
    this.reduceMotion = false,
    this.fastText = false,
  });

  Map<String, dynamic> toJson() => {
        'master': master,
        'music': music,
        'sfx': sfx,
        'muted': muted,
        'reduceMotion': reduceMotion,
        'fastText': fastText,
      };

  factory Settings.fromJson(Map<String, dynamic> j) => Settings(
        master: (j['master'] as num?)?.toDouble() ?? 0.8,
        music: (j['music'] as num?)?.toDouble() ?? 0.5,
        sfx: (j['sfx'] as num?)?.toDouble() ?? 0.8,
        muted: j['muted'] as bool? ?? false,
        reduceMotion: j['reduceMotion'] as bool? ?? false,
        fastText: j['fastText'] as bool? ?? false,
      );
}
