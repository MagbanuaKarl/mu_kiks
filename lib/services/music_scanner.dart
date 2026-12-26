// lib/services/music_scanner.dart

import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:mu_kiks/core/utils/file_utils.dart';
import 'package:mu_kiks/core/utils/permission_utils.dart';
import 'package:mu_kiks/models/song_model.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class MusicScanResult {
  final List<Song> songs;
  final bool permissionGranted;
  final String? error;

  const MusicScanResult({
    required this.songs,
    required this.permissionGranted,
    this.error,
  });
}

class MusicScanner {
  static const MethodChannel _channel = MethodChannel('mukiks/media_store');

  /// In-memory cache of album artwork bytes keyed by song/album key.
  static final Map<String, Uint8List?> _artworkCache = {};

  /// Non-destructive library scan.
  ///
  /// On Android, queries MediaStore for all supported audio files without
  /// moving or modifying any files on disk. On other platforms, scans the
  /// user's music/documents directory read-only.
  static Future<MusicScanResult> scan({bool requestPermission = true}) async {
    try {
      final hasPermission = requestPermission
          ? await PermissionUtils.requestAllNeededPermissions()
          : await PermissionUtils.hasAudioPermission();

      if (!hasPermission) {
        return const MusicScanResult(
          songs: [],
          permissionGranted: false,
        );
      }

      if (Platform.isAndroid) {
        final songs = await _queryAndroidMediaStore();
        return MusicScanResult(songs: songs, permissionGranted: true);
      }

      final songs = await _scanFallbackDirectories();
      return MusicScanResult(songs: songs, permissionGranted: true);
    } catch (e, stack) {
      debugPrint('MusicScanner error: $e\n$stack');
      return MusicScanResult(
        songs: const [],
        permissionGranted: true,
        error: e.toString(),
      );
    }
  }

  /// Queries Android's native MediaStore via MethodChannel.
  static Future<List<Song>> _queryAndroidMediaStore() async {
    final List<dynamic>? rawList =
        await _channel.invokeMethod<List<dynamic>>('querySongs');
    if (rawList == null) return [];

    final songs = <Song>[];
    for (final entry in rawList) {
      if (entry is! Map) continue;
      final map = Map<String, dynamic>.from(entry);
      final path = (map['path'] ?? '') as String;
      final contentUri = map['contentUri'] as String?;
      if (path.isEmpty && (contentUri == null || contentUri.isEmpty)) {
        continue;
      }

      final id = map['id']?.toString() ?? Song.stableIdForPath(path);
      final rawTitle = (map['title'] as String?)?.trim();
      final title = (rawTitle != null && rawTitle.isNotEmpty)
          ? rawTitle
          : p.basenameWithoutExtension(path);

      final rawArtist = (map['artist'] as String?)?.trim();
      final artist = (rawArtist != null &&
              rawArtist.isNotEmpty &&
              rawArtist != '<unknown>')
          ? rawArtist
          : 'Unknown Artist';

      final rawAlbum = (map['album'] as String?)?.trim();
      final album =
          (rawAlbum != null && rawAlbum.isNotEmpty && rawAlbum != '<unknown>')
              ? rawAlbum
              : 'Unknown Album';

      final durationMs = (map['durationMs'] as num?)?.toInt() ?? 0;
      final dateAddedSec = (map['dateAddedSec'] as num?)?.toInt() ?? 0;
      final albumId = (map['albumId'] as num?)?.toInt();
      final folder = (map['folder'] as String?)?.trim().isNotEmpty == true
          ? (map['folder'] as String).trim()
          : FileUtils.folderNameFromPath(path);

      songs.add(Song(
        id: id,
        title: title,
        artist: artist,
        album: album,
        path: path,
        contentUri: contentUri,
        albumId: albumId,
        folder: folder,
        duration: Duration(milliseconds: durationMs),
        dateAdded: dateAddedSec > 0
            ? DateTime.fromMillisecondsSinceEpoch(dateAddedSec * 1000)
            : DateTime.now(),
      ));
    }

    return songs;
  }

  /// Loads embedded/MediaStore album artwork bytes for [song], cached in memory.
  static Future<Uint8List?> getAlbumArt(Song song) async {
    final cacheKey = song.albumId != null && song.albumId! > 0
        ? 'album_${song.albumId}'
        : 'song_${song.id}';

    if (_artworkCache.containsKey(cacheKey)) {
      return _artworkCache[cacheKey];
    }

    if (song.artworkPath != null && song.artworkPath!.isNotEmpty) {
      try {
        final file = File(song.artworkPath!);
        if (await file.exists()) {
          final bytes = await file.readAsBytes();
          _artworkCache[cacheKey] = bytes;
          return bytes;
        }
      } catch (_) {}
    }

    if (!Platform.isAndroid) {
      _artworkCache[cacheKey] = null;
      return null;
    }

    try {
      final bytes = await _channel.invokeMethod<Uint8List>('getAlbumArt', {
        'contentUri': song.contentUri,
        'albumId': song.albumId,
        'path': song.path,
      });
      _artworkCache[cacheKey] = bytes;
      return bytes;
    } catch (_) {
      _artworkCache[cacheKey] = null;
      return null;
    }
  }

  static void clearArtworkCache() => _artworkCache.clear();

  /// Read-only fallback directory scan for non-Android platforms or tests.
  static Future<List<Song>> _scanFallbackDirectories() async {
    final dirs = <Directory>[];
    try {
      final docs = await getApplicationDocumentsDirectory();
      dirs.add(docs);
    } catch (_) {}

    final songs = <Song>[];
    for (final dir in dirs) {
      if (!await dir.exists()) continue;
      await _walkReadOnly(dir, songs);
    }
    return songs;
  }

  static Future<void> _walkReadOnly(Directory dir, List<Song> out) async {
    try {
      await for (final entity in dir.list(followLinks: false)) {
        try {
          if (entity is File && FileUtils.isSupportedAudioFile(entity.path)) {
            final stat = await entity.stat();
            out.add(Song(
              id: Song.stableIdForPath(entity.path),
              title: p.basenameWithoutExtension(entity.path),
              artist: 'Unknown Artist',
              album: 'Unknown Album',
              path: entity.path,
              folder: FileUtils.folderNameFromPath(entity.path),
              duration: Duration.zero,
              dateAdded: stat.changed,
            ));
          } else if (entity is Directory) {
            final name = p.basename(entity.path);
            if (!name.startsWith('.')) {
              await _walkReadOnly(entity, out);
            }
          }
        } catch (_) {}
      }
    } catch (_) {}
  }
}
