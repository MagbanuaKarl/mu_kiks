// lib/providers/song_provider.dart

import 'package:flutter/material.dart';
import 'package:mu_kiks/models/song_model.dart';
import 'package:mu_kiks/services/app_preferences.dart';
import 'package:mu_kiks/services/music_scanner.dart';

class SongProvider extends ChangeNotifier {
  List<Song> _allScannedSongs = [];
  bool _isScanning = false;
  bool _permissionDenied = false;
  String? _errorMessage;

  int _minDurationSeconds = AppPreferences.defaultMinDurationSeconds;
  Set<String> _excludedFolders =
      AppPreferences.defaultExcludedFolders.map((e) => e.toLowerCase()).toSet();

  Set<String> _favoriteIds = {};
  List<String> _recentSongIds = [];
  Map<String, int> _playCounts = {};

  bool get isScanning => _isScanning;
  bool get permissionDenied => _permissionDenied;
  String? get errorMessage => _errorMessage;
  int get minDurationSeconds => _minDurationSeconds;
  Set<String> get excludedFolders => Set.unmodifiable(_excludedFolders);
  Set<String> get favoriteIds => Set.unmodifiable(_favoriteIds);
  List<String> get recentSongIds => List.unmodifiable(_recentSongIds);

  /// Visible songs after applying minimum duration and excluded-folder filters,
  /// enriched with persisted play counts.
  List<Song> get songs {
    return _allScannedSongs
        .where((song) {
          if (_minDurationSeconds > 0 &&
              song.duration > Duration.zero &&
              song.duration.inSeconds < _minDurationSeconds) {
            return false;
          }
          if (_excludedFolders.contains(song.displayFolder.toLowerCase())) {
            return false;
          }
          return true;
        })
        .map((song) => song.copyWith(playCount: _playCounts[song.id] ?? 0))
        .toList();
  }

  /// Total unfiltered songs discovered on device.
  int get totalDiscoveredCount => _allScannedSongs.length;

  /// All distinct folder names found on device (for Settings folder toggles).
  List<String> get allDiscoveredFolders {
    final set = <String>{};
    for (final song in _allScannedSongs) {
      set.add(song.displayFolder);
    }
    final list = set.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return list;
  }

  /// Persisted favorite songs currently available in the library.
  List<Song> get favoriteSongs {
    final map = {for (final s in songs) s.id: s};
    return _favoriteIds
        .map((id) => map[id])
        .whereType<Song>()
        .toList()
      ..sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
  }

  /// Recently played songs in most-recent-first order.
  List<Song> get recentSongs {
    final map = {for (final s in songs) s.id: s};
    return _recentSongIds.map((id) => map[id]).whereType<Song>().toList();
  }

  /// Grouped by album name.
  Map<String, List<Song>> get songsByAlbum {
    final grouped = <String, List<Song>>{};
    for (final song in songs) {
      grouped.putIfAbsent(song.displayAlbum, () => []).add(song);
    }
    return grouped;
  }

  /// Grouped by artist name.
  Map<String, List<Song>> get songsByArtist {
    final grouped = <String, List<Song>>{};
    for (final song in songs) {
      grouped.putIfAbsent(song.displayArtist, () => []).add(song);
    }
    return grouped;
  }

  /// Grouped by parent folder name.
  Map<String, List<Song>> get songsByFolder {
    final grouped = <String, List<Song>>{};
    for (final song in songs) {
      grouped.putIfAbsent(song.displayFolder, () => []).add(song);
    }
    return grouped;
  }

  /// Loads persisted preferences (filters, favorites, recents, play counts).
  Future<void> loadPreferences() async {
    _minDurationSeconds = await AppPreferences.getMinDurationSeconds();
    final excluded = await AppPreferences.getExcludedFolders();
    _excludedFolders = excluded.map((e) => e.toLowerCase()).toSet();
    _favoriteIds = await AppPreferences.getFavoriteSongIds();
    _recentSongIds = await AppPreferences.getRecentSongIds();
    _playCounts = await AppPreferences.getPlayCounts();
    notifyListeners();
  }

  /// Non-destructive library scan.
  Future<void> scanSongs({bool requestPermission = true}) async {
    if (_isScanning) return;
    _isScanning = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await MusicScanner.scan(
        requestPermission: requestPermission,
      );
      _permissionDenied = !result.permissionGranted;
      _errorMessage = result.error;
      if (result.permissionGranted) {
        _allScannedSongs = result.songs;
      }
    } catch (e) {
      _errorMessage = 'Failed to scan library: $e';
    } finally {
      _isScanning = false;
      notifyListeners();
    }
  }

  /// Updates the minimum duration filter (in seconds) immediately.
  Future<void> setMinDurationSeconds(int seconds) async {
    _minDurationSeconds = seconds;
    await AppPreferences.setMinDurationSeconds(seconds);
    notifyListeners();
  }

  /// Toggles whether [folderName] is excluded from the library.
  Future<void> toggleFolderExcluded(String folderName) async {
    final key = folderName.toLowerCase();
    if (_excludedFolders.contains(key)) {
      _excludedFolders.remove(key);
    } else {
      _excludedFolders.add(key);
    }
    await AppPreferences.setExcludedFolders(_excludedFolders.toList());
    notifyListeners();
  }

  bool isFolderExcluded(String folderName) =>
      _excludedFolders.contains(folderName.toLowerCase());

  // --- Favorites, Recents & Play Counts ---

  bool isFavorite(String songId) => _favoriteIds.contains(songId);

  Future<void> toggleFavorite(Song song) async {
    if (_favoriteIds.contains(song.id)) {
      _favoriteIds.remove(song.id);
    } else {
      _favoriteIds.add(song.id);
    }
    await AppPreferences.setFavoriteSongIds(_favoriteIds);
    notifyListeners();
  }

  Future<void> recordSongPlayed(Song song) async {
    _playCounts[song.id] = (_playCounts[song.id] ?? 0) + 1;
    _recentSongIds.remove(song.id);
    _recentSongIds.insert(0, song.id);
    if (_recentSongIds.length > 50) {
      _recentSongIds = _recentSongIds.sublist(0, 50);
    }
    notifyListeners();
    await AppPreferences.setPlayCounts(_playCounts);
    await AppPreferences.setRecentSongIds(_recentSongIds);
  }

  /// For tests or manual injection.
  void setSongsForTest(List<Song> songs) {
    _allScannedSongs = List<Song>.from(songs);
    _permissionDenied = false;
    _errorMessage = null;
    notifyListeners();
  }

  void addSong(Song song) {
    _allScannedSongs.add(song);
    notifyListeners();
  }

  void removeSong(String id) {
    _allScannedSongs.removeWhere((song) => song.id == id);
    notifyListeners();
  }

  void clearSongs() {
    _allScannedSongs.clear();
    notifyListeners();
  }
}
