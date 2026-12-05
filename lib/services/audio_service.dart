import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

import 'storage_service.dart';

/// Handles low-latency sound effects and tactile haptic feedback.
class AudioService {
  AudioService(this._storage);

  final StorageService _storage;
  final List<AudioPlayer> _pool = [];
  int _poolIndex = 0;
  bool _initialized = false;

  static const int _poolSize = 6;

  void init() {
    if (_initialized) return;
    _initialized = true;
    for (var i = 0; i < _poolSize; i++) {
      final player = AudioPlayer()..setReleaseMode(ReleaseMode.stop);
      _pool.add(player);
    }
  }

  Future<void> _play(String asset, {double volume = 0.85}) async {
    if (!_storage.soundEnabled || _pool.isEmpty) return;
    try {
      final player = _pool[_poolIndex];
      _poolIndex = (_poolIndex + 1) % _pool.length;
      await player.setVolume(volume);
      await player.play(AssetSource('audio/$asset'));
    } catch (_) {
      // Ignore audio errors on platforms without audio output (e.g. headless tests)
    }
  }

  void playDrop() {
    _play('drop.wav', volume: 0.65);
    hapticLight();
  }

  void playMerge(int newTier, {int combo = 1}) {
    if (newTier <= 3) {
      _play('merge_low.wav', volume: 0.8);
    } else if (newTier <= 7) {
      _play('merge_mid.wav', volume: 0.85);
    } else {
      _play('merge_high.wav', volume: 0.95);
    }

    if (combo >= 2) {
      _play('combo.wav', volume: 0.65);
    }

    if (newTier >= 6 || combo >= 2) {
      hapticMedium();
    } else {
      hapticLight();
    }
  }

  void playPowerUp() {
    _play('powerup.wav', volume: 0.9);
    hapticMedium();
  }

  void playGameOver() {
    _play('gameover.wav', volume: 0.9);
    hapticHeavy();
  }

  void playClick() {
    _play('click.wav', volume: 0.55);
    hapticSelection();
  }

  void hapticLight() {
    if (_storage.hapticsEnabled) HapticFeedback.lightImpact();
  }

  void hapticMedium() {
    if (_storage.hapticsEnabled) HapticFeedback.mediumImpact();
  }

  void hapticHeavy() {
    if (_storage.hapticsEnabled) HapticFeedback.heavyImpact();
  }

  void hapticSelection() {
    if (_storage.hapticsEnabled) HapticFeedback.selectionClick();
  }

  Future<void> dispose() async {
    for (final player in _pool) {
      await player.dispose();
    }
    _pool.clear();
  }
}
