import 'package:audioplayers/audioplayers.dart';

import 'save_service.dart';

enum Sfx { tap, confirm, back, alert, jump, arrive, discovery, decision, success, failure, upgrade }

/// Short UI sounds plus one ambient bridge loop. Every call is fire-and-forget
/// and failure-tolerant: audio must never break the game (e.g. browser autoplay
/// rules, missing devices, or tests).
class AudioService {
  final bool silent;
  Settings settings;
  AudioService(this.settings, {this.silent = false});

  AudioPlayer? _music;
  final List<AudioPlayer> _pool = [];
  int _next = 0;
  bool _musicRequested = false;

  static const _files = {
    Sfx.tap: 'ui_tap',
    Sfx.confirm: 'ui_confirm',
    Sfx.back: 'ui_back',
    Sfx.alert: 'alert',
    Sfx.jump: 'jump',
    Sfx.arrive: 'arrive',
    Sfx.discovery: 'discovery',
    Sfx.decision: 'decision',
    Sfx.success: 'success',
    Sfx.failure: 'failure',
    Sfx.upgrade: 'upgrade',
  };

  double get _sfxVol => settings.muted ? 0 : settings.master * settings.sfx;
  double get _musicVol => settings.muted ? 0 : settings.master * settings.music * 0.6;

  void play(Sfx s) {
    if (silent || _sfxVol <= 0) return;
    try {
      if (_pool.isEmpty) {
        for (var i = 0; i < 4; i++) {
          _pool.add(AudioPlayer()..setReleaseMode(ReleaseMode.stop));
        }
      }
      final p = _pool[_next++ % _pool.length];
      p.stop().then((_) => p.play(AssetSource('audio/${_files[s]}.wav'), volume: _sfxVol)).catchError((_) {});
    } catch (_) {}
  }

  /// Starts the ambient loop. Call after a user gesture (browser autoplay rules).
  void startMusic() {
    if (silent || _musicRequested) return;
    _musicRequested = true;
    try {
      _music = AudioPlayer();
      _music!.setReleaseMode(ReleaseMode.loop).then((_) {
        return _music!.play(AssetSource('audio/ambient_bridge.wav'), volume: _musicVol);
      }).catchError((_) {});
    } catch (_) {}
  }

  void apply(Settings s) {
    settings = s;
    try {
      _music?.setVolume(_musicVol).catchError((_) {});
    } catch (_) {}
  }
}
