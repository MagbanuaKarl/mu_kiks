// lib/providers/player_provider.dart
import 'dart:async';
import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:mu_kiks/models/import.dart';
import 'package:mu_kiks/services/app_preferences.dart';
import 'package:mu_kiks/services/audio_player_handler.dart';

class PlayerProvider extends ChangeNotifier {
  final AudioHandler _handler;
  void Function(Song song)? onSongPlayed;

  List<Song> _playlist = [];

  StreamSubscription<PlaybackState>? _playbackSub;
  StreamSubscription<MediaItem?>? _mediaItemSub;
  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<Duration?>? _durationSub;

  Song? _currentSong;
  String? _lastRecordedSongId;
  bool _isPlaying = false;
  double _playbackSpeed = 1.0;

  /// High-frequency position/duration updates use ValueNotifiers so only
  /// scrubber/progress widgets rebuild on each tick (~5Hz).
  final ValueNotifier<Duration> positionNotifier =
      ValueNotifier<Duration>(Duration.zero);
  final ValueNotifier<Duration> durationNotifier =
      ValueNotifier<Duration>(Duration.zero);

  // --- Sleep Timer ---
  Timer? _sleepTimer;
  Duration? _sleepTimerRemaining;
  bool _sleepAfterCurrentTrack = false;

  PlayerProvider(this._handler, {this.onSongPlayed}) {
    _listenToHandler();
    _attachPlayerStreams();
  }

  // --- Public getters ---
  Song? get currentSong => _currentSong;
  bool get isPlaying => _isPlaying;
  List<Song> get playlist => List.unmodifiable(_playlist);
  double get playbackSpeed => _playbackSpeed;

  bool get isShuffling =>
      _handler.playbackState.value.shuffleMode == AudioServiceShuffleMode.all;
  bool get isLoopingOne =>
      _handler.playbackState.value.repeatMode == AudioServiceRepeatMode.one;
  bool get isLooping =>
      _handler.playbackState.value.repeatMode == AudioServiceRepeatMode.all;

  Duration get currentPosition => positionNotifier.value;
  Duration get totalDuration => durationNotifier.value;

  double get progress {
    final totalMs = durationNotifier.value.inMilliseconds;
    if (totalMs <= 0) return 0.0;
    return (positionNotifier.value.inMilliseconds / totalMs).clamp(0.0, 1.0);
  }

  Duration? get sleepTimerRemaining => _sleepTimerRemaining;
  bool get sleepAfterCurrentTrack => _sleepAfterCurrentTrack;
  bool get hasSleepTimer =>
      _sleepTimerRemaining != null || _sleepAfterCurrentTrack;

  int get currentQueueIndex {
    if (_handler is AudioPlayerHandler) {
      return _handler.player.currentIndex ?? -1;
    }
    if (_currentSong == null) return -1;
    return _playlist.indexWhere((s) => s.id == _currentSong!.id);
  }

  // --- Core playback controls ---
  Future<void> play() async {
    await _handler.play();
  }

  Future<void> pause() async {
    await _handler.pause();
    _persistSession();
  }

  Future<void> skipNext() async {
    if (_playlist.isEmpty) return;
    await _handler.skipToNext();
  }

  Future<void> skipPrevious() async {
    if (_playlist.isEmpty) return;
    await _handler.skipToPrevious();
  }

  Future<void> seek(Duration position) async {
    await _handler.seek(position);
    positionNotifier.value = position;
  }

  void togglePlayPause() {
    _isPlaying ? pause() : play();
  }

  // --- Playlist & Queue management ---
  Future<void> setPlaylist(List<Song> songs, {int startIndex = 0}) async {
    _playlist = List<Song>.from(songs);
    if (_playlist.isEmpty) {
      _currentSong = null;
      positionNotifier.value = Duration.zero;
      durationNotifier.value = Duration.zero;
      notifyListeners();
      return;
    }

    final safeIndex = startIndex.clamp(0, _playlist.length - 1);

    if (_handler is AudioPlayerHandler) {
      await _handler.setPlaylist(_playlist, initialIndex: safeIndex);
    } else {
      await _handler.customAction('setPlaylist', {
        'songs': _playlist.map((s) => s.toJson()).toList(),
      });
      await _handler.skipToQueueItem(safeIndex);
      durationNotifier.value = _playlist[safeIndex].duration;
    }

    _currentSong = _playlist[safeIndex];
    _notifySongStarted(_currentSong!);
    notifyListeners();
  }

  Future<void> playFromPlaylist(
    List<Song> songs, {
    Song? startSong,
    int startIndex = 0,
  }) async {
    if (songs.isEmpty) return;
    if (startSong != null) {
      final idx = songs.indexWhere((s) => s.id == startSong.id);
      if (idx != -1) startIndex = idx;
    }
    await setPlaylist(songs, startIndex: startIndex);
    await play();
  }

  Future<void> jumpToQueueIndex(int index) async {
    if (index < 0 || index >= _playlist.length) return;
    await _handler.skipToQueueItem(index);
    if (!_isPlaying) {
      await play();
    }
  }

  Future<void> removeFromQueue(int index) async {
    if (index < 0 || index >= _playlist.length) return;
    _playlist.removeAt(index);
    if (_handler is AudioPlayerHandler) {
      await _handler.removeQueueItemAtIndex(index);
    }
    if (_playlist.isEmpty) {
      _currentSong = null;
    }
    notifyListeners();
  }

  Future<void> reorderQueue(int oldIndex, int newIndex) async {
    if (oldIndex < 0 || oldIndex >= _playlist.length) return;
    if (newIndex > oldIndex) newIndex -= 1;
    if (newIndex < 0 || newIndex >= _playlist.length || oldIndex == newIndex) {
      return;
    }
    final moved = _playlist.removeAt(oldIndex);
    _playlist.insert(newIndex, moved);
    if (_handler is AudioPlayerHandler) {
      await _handler.reorderQueue(oldIndex, newIndex);
    }
    notifyListeners();
  }

  Future<void> playNextInQueue(Song song) async {
    if (_playlist.isEmpty) {
      await playFromPlaylist([song]);
      return;
    }
    final insertAt = (currentQueueIndex + 1).clamp(0, _playlist.length);
    _playlist.insert(insertAt, song);
    if (_handler is AudioPlayerHandler) {
      await _handler.insertNext(song);
    }
    notifyListeners();
  }

  // --- Shuffle / Repeat / Speed ---
  Future<void> toggleShuffle() async {
    final state = _handler.playbackState.value;
    final newMode = state.shuffleMode == AudioServiceShuffleMode.all
        ? AudioServiceShuffleMode.none
        : AudioServiceShuffleMode.all;

    await _handler.setShuffleMode(newMode);
    await AppPreferences.setLastShuffle(
      newMode == AudioServiceShuffleMode.all,
    );
    notifyListeners();
  }

  Future<void> toggleLoop() async {
    final current = _handler.playbackState.value.repeatMode;
    final newMode = switch (current) {
      AudioServiceRepeatMode.none => AudioServiceRepeatMode.all,
      AudioServiceRepeatMode.all => AudioServiceRepeatMode.one,
      AudioServiceRepeatMode.one => AudioServiceRepeatMode.none,
      _ => AudioServiceRepeatMode.none,
    };

    await _handler.setRepeatMode(newMode);
    await AppPreferences.setLastRepeatMode(newMode.name);
    notifyListeners();
  }

  Future<void> setPlaybackSpeed(double speed) async {
    _playbackSpeed = speed.clamp(0.5, 2.0);
    await _handler.setSpeed(_playbackSpeed);
    await AppPreferences.setPlaybackSpeed(_playbackSpeed);
    notifyListeners();
  }

  // --- Sleep Timer ---
  void setSleepTimer(Duration duration) {
    cancelSleepTimer(notify: false);
    _sleepTimerRemaining = duration;
    _sleepTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final remaining = _sleepTimerRemaining;
      if (remaining == null || remaining.inSeconds <= 1) {
        timer.cancel();
        _sleepTimer = null;
        _sleepTimerRemaining = null;
        pause();
        notifyListeners();
      } else {
        _sleepTimerRemaining = remaining - const Duration(seconds: 1);
        notifyListeners();
      }
    });
    notifyListeners();
  }

  void setSleepAfterCurrentTrack() {
    cancelSleepTimer(notify: false);
    _sleepAfterCurrentTrack = true;
    notifyListeners();
  }

  void cancelSleepTimer({bool notify = true}) {
    _sleepTimer?.cancel();
    _sleepTimer = null;
    _sleepTimerRemaining = null;
    _sleepAfterCurrentTrack = false;
    if (notify) notifyListeners();
  }

  // --- Session Restoration ---
  Future<void> restoreSession(List<Song> librarySongs) async {
    final savedSpeed = await AppPreferences.getPlaybackSpeed();
    _playbackSpeed = savedSpeed;
    await _handler.setSpeed(savedSpeed);

    final savedShuffle = await AppPreferences.getLastShuffle();
    if (savedShuffle) {
      await _handler.setShuffleMode(AudioServiceShuffleMode.all);
    }

    final savedRepeat = await AppPreferences.getLastRepeatMode();
    final repeatMode = switch (savedRepeat) {
      'all' => AudioServiceRepeatMode.all,
      'one' => AudioServiceRepeatMode.one,
      _ => AudioServiceRepeatMode.none,
    };
    if (repeatMode != AudioServiceRepeatMode.none) {
      await _handler.setRepeatMode(repeatMode);
    }

    if (librarySongs.isEmpty) return;

    final lastId = await AppPreferences.getLastPlayedSongId();
    if (lastId == null) return;

    final idx = librarySongs.indexWhere((s) => s.id == lastId);
    if (idx == -1) return;

    final lastPosMs = await AppPreferences.getLastPlayedPositionMs();
    _playlist = List<Song>.from(librarySongs);
    _lastRecordedSongId = lastId; // Don't double-count restored session
    if (_handler is AudioPlayerHandler) {
      await _handler.setPlaylist(_playlist, initialIndex: idx);
      if (lastPosMs > 0) {
        await _handler.seek(Duration(milliseconds: lastPosMs));
        positionNotifier.value = Duration(milliseconds: lastPosMs);
      }
    }
    _currentSong = _playlist[idx];
    notifyListeners();
  }

  void _persistSession() {
    final song = _currentSong;
    if (song == null) return;
    AppPreferences.savePlaybackSession(
      songId: song.id,
      positionMs: positionNotifier.value.inMilliseconds,
    );
  }

  void _notifySongStarted(Song song) {
    if (_lastRecordedSongId == song.id) return;
    _lastRecordedSongId = song.id;
    onSongPlayed?.call(song);
    _persistSession();
  }

  // --- Internal listening ---
  void _attachPlayerStreams() {
    if (_handler is! AudioPlayerHandler) return;
    _positionSub = _handler.player.positionStream.listen((pos) {
      positionNotifier.value = pos;
    });
    _durationSub = _handler.player.durationStream.listen((dur) {
      if (dur != null) {
        durationNotifier.value = dur;
      }
    });
  }

  void _listenToHandler() {
    _playbackSub = _handler.playbackState.listen((state) {
      final wasPlaying = _isPlaying;
      _isPlaying = state.playing;
      if (wasPlaying != _isPlaying) {
        if (!_isPlaying) _persistSession();
        notifyListeners();
      }
    });

    _mediaItemSub = _handler.mediaItem.listen((item) {
      if (item == null) return;
      final incoming = Song.fromMediaItem(item);
      final songChanged = _currentSong?.id != incoming.id;

      if (songChanged && _sleepAfterCurrentTrack && _currentSong != null) {
        _sleepAfterCurrentTrack = false;
        pause();
      }

      _currentSong = incoming;
      if (item.duration != null && item.duration! > Duration.zero) {
        durationNotifier.value = item.duration!;
      }
      if (songChanged) {
        _notifySongStarted(incoming);
      }
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _sleepTimer?.cancel();
    _playbackSub?.cancel();
    _mediaItemSub?.cancel();
    _positionSub?.cancel();
    _durationSub?.cancel();
    positionNotifier.dispose();
    durationNotifier.dispose();
    super.dispose();
  }
}
