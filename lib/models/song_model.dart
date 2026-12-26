// lib/models/song_model.dart

import 'package:equatable/equatable.dart';
import 'package:audio_service/audio_service.dart';
import 'package:mu_kiks/core/utils/file_utils.dart';

class Song extends Equatable {
  final String id; // Deterministic MediaStore ID or path hash
  final String title;
  final String artist;
  final String album;
  final String path;
  final String? contentUri; // Android MediaStore content:// URI
  final int? albumId; // Android MediaStore album ID for artwork lookup
  final String folder; // Parent folder name for folder browsing/filtering
  final Duration duration;
  final String? artworkPath; // Optional local cover art path
  final DateTime dateAdded; // For sorting by time added
  final int playCount; // For sorting by most played

  const Song({
    required this.id,
    required this.title,
    required this.artist,
    required this.album,
    required this.path,
    this.contentUri,
    this.albumId,
    this.folder = '',
    required this.duration,
    this.artworkPath,
    required this.dateAdded,
    this.playCount = 0,
  });

  /// Deterministic FNV-1a 64-bit-like hash for paths when MediaStore ID is absent.
  static String stableIdForPath(String filePath) {
    final normalized = filePath.toLowerCase().replaceAll('\\', '/');
    var hash = 0x811c9dc5;
    for (var i = 0; i < normalized.length; i++) {
      hash ^= normalized.codeUnitAt(i);
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    return 'path_${hash.toRadixString(16)}_${normalized.length}';
  }

  // ---------- Persistence (Map/JSON) ----------

  factory Song.fromMap(Map<String, dynamic> map) {
    final path = (map['path'] ?? '') as String;
    final folder = (map['folder'] as String?)?.isNotEmpty == true
        ? map['folder'] as String
        : FileUtils.folderNameFromPath(path);

    return Song(
      id: (map['id'] ?? stableIdForPath(path)).toString(),
      title: (map['title'] ?? 'Unknown Title') as String,
      artist: (map['artist'] ?? 'Unknown Artist') as String,
      album: (map['album'] ?? 'Unknown Album') as String,
      path: path,
      contentUri: map['contentUri'] as String?,
      albumId: map['albumId'] is int
          ? map['albumId'] as int
          : int.tryParse(map['albumId']?.toString() ?? ''),
      folder: folder,
      duration: Duration(milliseconds: (map['duration'] ?? 0) as int),
      artworkPath: map['artworkPath'] as String?,
      dateAdded: map['dateAdded'] is int
          ? DateTime.fromMillisecondsSinceEpoch(map['dateAdded'] as int)
          : DateTime.tryParse(map['dateAdded']?.toString() ?? '') ??
              DateTime.now(),
      playCount: (map['playCount'] is int)
          ? map['playCount'] as int
          : int.tryParse(map['playCount']?.toString() ?? '0') ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'artist': artist,
      'album': album,
      'path': path,
      'contentUri': contentUri,
      'albumId': albumId,
      'folder': folder,
      'duration': duration.inMilliseconds,
      'artworkPath': artworkPath,
      'dateAdded': dateAdded.toIso8601String(),
      'playCount': playCount,
    };
  }

  factory Song.fromJson(Map<String, dynamic> json) => Song.fromMap(json);
  Map<String, dynamic> toJson() => toMap();

  // ---------- AudioService interop ----------

  /// Preferred URI for playback (content:// on Android MediaStore, else file://).
  Uri get playbackUri {
    if (contentUri != null && contentUri!.isNotEmpty) {
      return Uri.parse(contentUri!);
    }
    return Uri.file(path);
  }

  /// Convert Song → MediaItem (used by AudioHandler queue).
  MediaItem toMediaItem() {
    Uri? artUri;
    if (artworkPath != null && artworkPath!.isNotEmpty) {
      artUri = Uri.file(artworkPath!);
    } else if (albumId != null && albumId! > 0) {
      artUri = Uri.parse('content://media/external/audio/albumart/$albumId');
    }

    return MediaItem(
      id: id,
      title: title,
      artist: displayArtist,
      album: displayAlbum,
      duration: duration,
      artUri: artUri,
      extras: {
        'id': id,
        'title': title,
        'artist': artist,
        'album': album,
        'path': path,
        'contentUri': contentUri,
        'albumId': albumId,
        'folder': folder,
        'duration': duration.inMilliseconds,
        'artworkPath': artworkPath,
        'dateAdded': dateAdded.toIso8601String(),
        'playCount': playCount,
      },
    );
  }

  /// Convert MediaItem → Song (used by PlayerProvider when listening to mediaItem).
  factory Song.fromMediaItem(MediaItem item) {
    final extras = item.extras ?? const <String, dynamic>{};
    final path = (extras['path'] ?? item.id).toString();
    final folder = (extras['folder'] as String?)?.isNotEmpty == true
        ? extras['folder'] as String
        : FileUtils.folderNameFromPath(path);

    String? artworkFromExtras = extras['artworkPath'] as String?;
    String? artworkFromUri =
        item.artUri?.scheme == 'file' ? item.artUri?.path : null;
    final artwork = artworkFromExtras ?? artworkFromUri;

    return Song(
      id: (extras['id'] ?? item.id).toString(),
      title: item.title,
      artist: item.artist ?? 'Unknown Artist',
      album: item.album ?? 'Unknown Album',
      path: path,
      contentUri: extras['contentUri'] as String?,
      albumId: extras['albumId'] is int
          ? extras['albumId'] as int
          : int.tryParse(extras['albumId']?.toString() ?? ''),
      folder: folder,
      duration: item.duration ??
          Duration(milliseconds: (extras['duration'] ?? 0) as int),
      artworkPath: artwork,
      dateAdded: extras['dateAdded'] is int
          ? DateTime.fromMillisecondsSinceEpoch(extras['dateAdded'] as int)
          : DateTime.tryParse(extras['dateAdded']?.toString() ?? '') ??
              DateTime.now(),
      playCount: (extras['playCount'] is int)
          ? extras['playCount'] as int
          : int.tryParse(extras['playCount']?.toString() ?? '0') ?? 0,
    );
  }

  // ---------- Utilities ----------

  Song copyWith({
    String? id,
    String? title,
    String? artist,
    String? album,
    String? path,
    String? contentUri,
    int? albumId,
    String? folder,
    Duration? duration,
    String? artworkPath,
    DateTime? dateAdded,
    int? playCount,
  }) {
    return Song(
      id: id ?? this.id,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      album: album ?? this.album,
      path: path ?? this.path,
      contentUri: contentUri ?? this.contentUri,
      albumId: albumId ?? this.albumId,
      folder: folder ?? this.folder,
      duration: duration ?? this.duration,
      artworkPath: artworkPath ?? this.artworkPath,
      dateAdded: dateAdded ?? this.dateAdded,
      playCount: playCount ?? this.playCount,
    );
  }

  bool get hasArtwork =>
      (artworkPath != null && artworkPath!.isNotEmpty) ||
      (albumId != null && albumId! > 0);
  String get displayArtist =>
      (artist.isNotEmpty && artist != '<unknown>') ? artist : 'Unknown Artist';
  String get displayAlbum =>
      (album.isNotEmpty && album != '<unknown>') ? album : 'Unknown Album';
  String get displayFolder =>
      folder.isNotEmpty ? folder : FileUtils.folderNameFromPath(path);

  @override
  List<Object?> get props => [
        id,
        title,
        artist,
        album,
        path,
        contentUri,
        albumId,
        folder,
        duration,
        artworkPath,
        dateAdded,
        playCount,
      ];
}
