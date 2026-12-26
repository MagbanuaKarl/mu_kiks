import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mu_kiks/config/theme.dart';
import 'package:mu_kiks/core/utils/file_utils.dart';
import 'package:mu_kiks/models/song_model.dart';
import 'package:mu_kiks/providers/player_provider.dart';
import 'package:mu_kiks/providers/playlist_provider.dart';
import 'package:mu_kiks/providers/song_provider.dart';
import 'package:mu_kiks/providers/theme_provider.dart';
import 'package:mu_kiks/views/home/home_screen.dart';
import 'package:mu_kiks/views/home/widgets/duration_slider.dart';
import 'package:mu_kiks/views/settings/settings_screen.dart';

class _FakeAudioHandler extends BaseAudioHandler with QueueHandler, SeekHandler {
  int playCalls = 0;
  int pauseCalls = 0;
  int skipNextCalls = 0;
  int skipPrevCalls = 0;
  double speed = 1.0;

  @override
  Future<void> play() async {
    playCalls++;
    playbackState.add(playbackState.value.copyWith(playing: true));
  }

  @override
  Future<void> pause() async {
    pauseCalls++;
    playbackState.add(playbackState.value.copyWith(playing: false));
  }

  @override
  Future<void> skipToNext() async {
    skipNextCalls++;
  }

  @override
  Future<void> skipToPrevious() async {
    skipPrevCalls++;
  }

  @override
  Future<void> setShuffleMode(AudioServiceShuffleMode shuffleMode) async {
    playbackState.add(playbackState.value.copyWith(shuffleMode: shuffleMode));
  }

  @override
  Future<void> setRepeatMode(AudioServiceRepeatMode repeatMode) async {
    playbackState.add(playbackState.value.copyWith(repeatMode: repeatMode));
  }

  @override
  Future<void> setSpeed(double newSpeed) async {
    speed = newSpeed;
  }

  @override
  Future<dynamic> customAction(
    String name, [
    Map<String, dynamic>? extras,
  ]) async {}
}

Song _makeSong(
  String id, {
  String title = 'Track',
  String artist = 'Artist',
  String album = 'Album',
  String folder = 'Music',
  Duration duration = const Duration(minutes: 3, seconds: 15),
  DateTime? dateAdded,
}) {
  return Song(
    id: id,
    title: title,
    artist: artist,
    album: album,
    path: '/storage/emulated/0/$folder/$title.mp3',
    folder: folder,
    duration: duration,
    dateAdded: dateAdded ?? DateTime(2026, 1, 1),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Song model & FileUtils', () {
    test('stableIdForPath is deterministic and case-insensitive', () {
      final a = Song.stableIdForPath('/Music/MySong.MP3');
      final b = Song.stableIdForPath('/music/mysong.mp3');
      final c = Song.stableIdForPath('/music/other.mp3');
      expect(a, equals(b));
      expect(a, isNot(equals(c)));
    });

    test('Song round-trips through Map and MediaItem', () {
      final song = _makeSong(
        '42',
        title: 'Midnight Drive',
        artist: 'Synthwave',
        album: 'Neon',
        folder: 'Downloads',
        duration: const Duration(minutes: 4, seconds: 20),
      );
      final fromMap = Song.fromMap(song.toMap());
      expect(fromMap, equals(song));

      final fromMedia = Song.fromMediaItem(song.toMediaItem());
      expect(fromMedia.id, equals(song.id));
      expect(fromMedia.title, equals(song.title));
      expect(fromMedia.folder, equals('Downloads'));
    });

    test('FileUtils recognizes multi-format audio files', () {
      expect(FileUtils.isSupportedAudioFile('track.mp3'), isTrue);
      expect(FileUtils.isSupportedAudioFile('track.FLAC'), isTrue);
      expect(FileUtils.isSupportedAudioFile('track.m4a'), isTrue);
      expect(FileUtils.isSupportedAudioFile('track.opus'), isTrue);
      expect(FileUtils.isSupportedAudioFile('notes.txt'), isFalse);
      expect(
        FileUtils.folderNameFromPath('/storage/emulated/0/Music/Rock/song.mp3'),
        equals('Rock'),
      );
    });
  });

  group('DurationSlider.formatDuration', () {
    test('formats sub-hour and >= 1 hour durations accurately', () {
      expect(
        DurationSlider.formatDuration(const Duration(seconds: 5)),
        equals('00:05'),
      );
      expect(
        DurationSlider.formatDuration(const Duration(minutes: 4, seconds: 32)),
        equals('04:32'),
      );
      expect(
        DurationSlider.formatDuration(
          const Duration(hours: 1, minutes: 5, seconds: 9),
        ),
        equals('1:05:09'),
      );
    });
  });

  group('SongProvider filters, favorites, recents & play counts', () {
    test('filters out short clips and excluded folders dynamically', () async {
      final provider = SongProvider();
      await provider.loadPreferences();
      provider.setSongsForTest([
        _makeSong('1', title: 'Full Song', duration: const Duration(minutes: 3)),
        _makeSong('2', title: 'Short SFX', duration: const Duration(seconds: 5)),
        _makeSong(
          '3',
          title: 'Voice Note',
          folder: 'WhatsApp Audio',
          duration: const Duration(minutes: 2),
        ),
      ]);

      expect(provider.songs.map((s) => s.id), equals(['1']));

      await provider.setMinDurationSeconds(0);
      expect(provider.songs.map((s) => s.id), equals(['1', '2']));

      await provider.toggleFolderExcluded('WhatsApp Audio');
      expect(provider.songs.map((s) => s.id), equals(['1', '2', '3']));
    });

    test('persists favorites, recents, and play counts', () async {
      final provider = SongProvider();
      await provider.loadPreferences();
      final s1 = _makeSong('1', title: 'Alpha');
      final s2 = _makeSong('2', title: 'Beta');
      provider.setSongsForTest([s1, s2]);

      await provider.toggleFavorite(s1);
      expect(provider.isFavorite('1'), isTrue);
      expect(provider.favoriteSongs.map((s) => s.id), equals(['1']));

      await provider.recordSongPlayed(s1);
      await provider.recordSongPlayed(s2);
      await provider.recordSongPlayed(s1);

      expect(provider.recentSongs.map((s) => s.id), equals(['1', '2']));
      expect(
        provider.songs.firstWhere((s) => s.id == '1').playCount,
        equals(2),
      );
    });
  });

  group('PlayerProvider controls & sleep timer', () {
    test('delegates skipNext/skipPrevious and toggles shuffle/repeat/speed',
        () async {
      final handler = _FakeAudioHandler();
      final player = PlayerProvider(handler);
      final songs = [_makeSong('1', title: 'One'), _makeSong('2', title: 'Two')];

      await player.playFromPlaylist(songs, startIndex: 0);
      expect(handler.playCalls, equals(1));
      expect(player.currentSong?.id, equals('1'));

      await player.skipNext();
      await player.skipPrevious();
      expect(handler.skipNextCalls, equals(1));
      expect(handler.skipPrevCalls, equals(1));

      await player.toggleShuffle();
      expect(player.isShuffling, isTrue);

      await player.toggleLoop();
      expect(player.isLooping, isTrue);
      await player.toggleLoop();
      expect(player.isLoopingOne, isTrue);

      await player.setPlaybackSpeed(1.5);
      expect(player.playbackSpeed, equals(1.5));
      expect(handler.speed, equals(1.5));

      player.setSleepTimer(const Duration(minutes: 15));
      expect(player.hasSleepTimer, isTrue);
      player.cancelSleepTimer();
      expect(player.hasSleepTimer, isFalse);

      player.dispose();
    });
  });

  group('Widget tests', () {
    testWidgets('HomeScreen updates when songs change and filters on search',
        (tester) async {
      final handler = _FakeAudioHandler();
      final songProvider = SongProvider();
      final initialSongs = [
        _makeSong('1', title: 'Aurora', artist: 'Nova'),
      ];
      songProvider.setSongsForTest(initialSongs);

      Widget buildApp(List<Song> songs) {
        return MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => ThemeProvider()),
            ChangeNotifierProvider.value(value: songProvider),
            ChangeNotifierProvider(create: (_) => PlaylistProvider()),
            ChangeNotifierProvider(create: (_) => PlayerProvider(handler)),
          ],
          child: MaterialApp(
            theme: darkTheme,
            home: HomeScreen(songs: songs),
          ),
        );
      }

      await tester.pumpWidget(buildApp(initialSongs));
      expect(find.text('Aurora'), findsOneWidget);

      final updatedSongs = [
        ...initialSongs,
        _makeSong('2', title: 'Solstice', artist: 'Echo'),
      ];
      songProvider.setSongsForTest(updatedSongs);
      await tester.pumpWidget(buildApp(updatedSongs));
      await tester.pump();
      expect(find.text('Solstice'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Solstice');
      await tester.pump();
      expect(find.text('Solstice'), findsWidgets);
      expect(find.text('Aurora'), findsNothing);
    });

    testWidgets('SettingsScreen renders all sections cleanly', (tester) async {
      final handler = _FakeAudioHandler();
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => ThemeProvider()),
            ChangeNotifierProvider(create: (_) => SongProvider()),
            ChangeNotifierProvider(create: (_) => PlaylistProvider()),
            ChangeNotifierProvider(create: (_) => PlayerProvider(handler)),
          ],
          child: MaterialApp(
            theme: darkTheme,
            home: const SettingsScreen(),
          ),
        ),
      );

      expect(find.text('Settings'), findsOneWidget);
      expect(find.text('Rescan Music Library'), findsOneWidget);
      expect(find.text('Minimum Track Duration'), findsOneWidget);
      expect(find.text('Playback Speed'), findsOneWidget);
      expect(find.text('Sleep Timer'), findsOneWidget);
    });
  });
}
