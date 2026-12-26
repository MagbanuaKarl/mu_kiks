import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class AppPreferences {
  static const _firstLaunchKey = 'isFirstLaunch';
  static const _minDurationSecondsKey = 'minDurationSeconds';
  static const _excludedFoldersKey = 'excludedFolders';
  static const _favoriteSongIdsKey = 'favoriteSongIds';
  static const _recentSongIdsKey = 'recentSongIds';
  static const _playCountsKey = 'playCounts';
  static const _lastSongIdKey = 'lastPlayedSongId';
  static const _lastPositionMsKey = 'lastPlayedPositionMs';
  static const _lastShuffleKey = 'lastShuffle';
  static const _lastRepeatModeKey = 'lastRepeatMode';
  static const _themeModeKey = 'themeMode';
  static const _accentColorKey = 'accentColorValue';
  static const _playbackSpeedKey = 'playbackSpeed';

  static const int defaultMinDurationSeconds = 30;
  static const List<String> defaultExcludedFolders = [
    'WhatsApp Audio',
    'WhatsApp Voice Notes',
    'Recordings',
    'Call',
    'Ringtones',
    'Notifications',
    'Alarms',
  ];

  static Future<bool> isFirstLaunch() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_firstLaunchKey) ?? true;
  }

  static Future<void> setFirstLaunchDone() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_firstLaunchKey, false);
  }

  // --- Library Filters ---

  static Future<int> getMinDurationSeconds() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_minDurationSecondsKey) ?? defaultMinDurationSeconds;
  }

  static Future<void> setMinDurationSeconds(int seconds) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_minDurationSecondsKey, seconds);
  }

  static Future<List<String>> getExcludedFolders() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_excludedFoldersKey) ??
        List<String>.from(defaultExcludedFolders);
  }

  static Future<void> setExcludedFolders(List<String> folders) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_excludedFoldersKey, folders);
  }

  // --- Favorites ---

  static Future<Set<String>> getFavoriteSongIds() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_favoriteSongIdsKey) ?? const []).toSet();
  }

  static Future<void> setFavoriteSongIds(Set<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_favoriteSongIdsKey, ids.toList());
  }

  // --- Recently Played (ordered, most recent first) ---

  static Future<List<String>> getRecentSongIds() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_recentSongIdsKey) ?? [];
  }

  static Future<void> setRecentSongIds(List<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_recentSongIdsKey, ids.take(50).toList());
  }

  // --- Play Counts ---

  static Future<Map<String, int>> getPlayCounts() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_playCountsKey);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map((k, v) => MapEntry(k, (v as num).toInt()));
    } catch (_) {
      return {};
    }
  }

  static Future<void> setPlayCounts(Map<String, int> counts) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_playCountsKey, jsonEncode(counts));
  }

  // --- Playback Session Restoration ---

  static Future<String?> getLastPlayedSongId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_lastSongIdKey);
  }

  static Future<int> getLastPlayedPositionMs() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_lastPositionMsKey) ?? 0;
  }

  static Future<void> savePlaybackSession({
    required String songId,
    required int positionMs,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastSongIdKey, songId);
    await prefs.setInt(_lastPositionMsKey, positionMs);
  }

  static Future<bool> getLastShuffle() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_lastShuffleKey) ?? false;
  }

  static Future<void> setLastShuffle(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_lastShuffleKey, enabled);
  }

  static Future<String> getLastRepeatMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_lastRepeatModeKey) ?? 'none';
  }

  static Future<void> setLastRepeatMode(String mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastRepeatModeKey, mode);
  }

  static Future<double> getPlaybackSpeed() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble(_playbackSpeedKey) ?? 1.0;
  }

  static Future<void> setPlaybackSpeed(double speed) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_playbackSpeedKey, speed);
  }

  // --- Theme ---

  static Future<String> getThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_themeModeKey) ?? 'dark';
  }

  static Future<void> setThemeMode(String mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeModeKey, mode);
  }

  static Future<int?> getAccentColorValue() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_accentColorKey);
  }

  static Future<void> setAccentColorValue(int colorValue) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_accentColorKey, colorValue);
  }
}
