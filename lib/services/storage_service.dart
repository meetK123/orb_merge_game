import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists player progress, settings, and monetization entitlements.
class StorageService extends ChangeNotifier {
  static const _kHighScore = 'high_score';
  static const _kCoins = 'coins';
  static const _kSoundEnabled = 'sound_enabled';
  static const _kHapticsEnabled = 'haptics_enabled';
  static const _kAdsRemoved = 'ads_removed';
  static const _kGamesPlayed = 'games_played';
  static const _kHasSeenTutorial = 'has_seen_tutorial';
  static const _kMaxUnlockedTier = 'max_unlocked_tier';

  SharedPreferences? _prefs;

  int _highScore = 0;
  int _coins = 60; // Friendly starter coins so players can try a power-up early
  bool _soundEnabled = true;
  bool _hapticsEnabled = true;
  bool _adsRemoved = false;
  int _gamesPlayed = 0;
  bool _hasSeenTutorial = false;
  int _maxUnlockedTier = 5;

  int get highScore => _highScore;
  int get coins => _coins;
  bool get soundEnabled => _soundEnabled;
  bool get hapticsEnabled => _hapticsEnabled;
  bool get adsRemoved => _adsRemoved;
  int get gamesPlayed => _gamesPlayed;
  bool get hasSeenTutorial => _hasSeenTutorial;
  int get maxUnlockedTier => _maxUnlockedTier;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    _highScore = _prefs?.getInt(_kHighScore) ?? 0;
    _coins = _prefs?.getInt(_kCoins) ?? 60;
    _soundEnabled = _prefs?.getBool(_kSoundEnabled) ?? true;
    _hapticsEnabled = _prefs?.getBool(_kHapticsEnabled) ?? true;
    _adsRemoved = _prefs?.getBool(_kAdsRemoved) ?? false;
    _gamesPlayed = _prefs?.getInt(_kGamesPlayed) ?? 0;
    _hasSeenTutorial = _prefs?.getBool(_kHasSeenTutorial) ?? false;
    _maxUnlockedTier = _prefs?.getInt(_kMaxUnlockedTier) ?? 5;
    notifyListeners();
  }

  Future<bool> updateHighScore(int score) async {
    if (score <= _highScore) return false;
    _highScore = score;
    await _prefs?.setInt(_kHighScore, _highScore);
    notifyListeners();
    return true;
  }

  Future<void> addCoins(int amount) async {
    if (amount <= 0) return;
    _coins += amount;
    await _prefs?.setInt(_kCoins, _coins);
    notifyListeners();
  }

  Future<bool> spendCoins(int amount) async {
    if (_coins < amount) return false;
    _coins -= amount;
    await _prefs?.setInt(_kCoins, _coins);
    notifyListeners();
    return true;
  }

  Future<void> incrementGamesPlayed() async {
    _gamesPlayed++;
    await _prefs?.setInt(_kGamesPlayed, _gamesPlayed);
  }

  Future<void> setSoundEnabled(bool enabled) async {
    _soundEnabled = enabled;
    await _prefs?.setBool(_kSoundEnabled, enabled);
    notifyListeners();
  }

  Future<void> setHapticsEnabled(bool enabled) async {
    _hapticsEnabled = enabled;
    await _prefs?.setBool(_kHapticsEnabled, enabled);
    notifyListeners();
  }

  Future<void> setAdsRemoved(bool removed) async {
    _adsRemoved = removed;
    await _prefs?.setBool(_kAdsRemoved, removed);
    notifyListeners();
  }

  Future<void> markTutorialSeen() async {
    _hasSeenTutorial = true;
    await _prefs?.setBool(_kHasSeenTutorial, true);
    notifyListeners();
  }

  /// Unlocks a newly discovered orb tier and returns true if it's a new record.
  Future<bool> unlockTier(int tier) async {
    if (tier <= _maxUnlockedTier) return false;
    _maxUnlockedTier = tier;
    await _prefs?.setInt(_kMaxUnlockedTier, _maxUnlockedTier);
    notifyListeners();
    return true;
  }
}
