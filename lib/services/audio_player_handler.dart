import 'dart:async';
import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:mu_kiks/models/import.dart';

class AudioPlayerHandler extends BaseAudioHandler
    with QueueHandler, SeekHandler {
  final AudioPlayer _player = AudioPlayer();
  final List<MediaItem> _mediaItems = <MediaItem>[];
  ConcatenatingAudioSource? _playlistSource;

  StreamSubscription<AudioInterruptionEvent>? _interruptionSub;
  StreamSubscription<void>? _noisySub;
  bool _resumeAfterInterruption = false;

  AudioPlayer get player => _player;

  AudioPlayerHandler() {
    _configureAudioSession();
    _forwardState();
  }

  Future<void> _configureAudioSession() async {
    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.music());

      // Pause playback when headphones/Bluetooth audio disconnect.
      _noisySub = session.becomingNoisyEventStream.listen((_) {
        if (_player.playing) {
          pause();
        }
      });

      // Handle incoming calls, alarms, and other media apps gracefully.
      _interruptionSub = session.interruptionEventStream.listen((event) {
        if (event.begin) {
          switch (event.type) {
            case AudioInterruptionType.duck:
              _player.setVolume(0.3);
              break;
            case AudioInterruptionType.pause:
            case AudioInterruptionType.unknown:
              if (_player.playing) {
                _resumeAfterInterruption = true;
                pause();
              }
              break;
          }
        } else {
          switch (event.type) {
            case AudioInterruptionType.duck:
              _player.setVolume(1.0);
              break;
            case AudioInterruptionType.pause:
              if (_resumeAfterInterruption) {
                _resumeAfterInterruption = false;
                play();
              }
              break;
            case AudioInterruptionType.unknown:
              _resumeAfterInterruption = false;
              break;
          }
        }
      });
    } catch (e) {
      debugPrint('AudioSession setup warning: $e');
    }
  }

  /// Load a playlist into the queue using non-destructive URIs.
  Future<void> setPlaylist(List<Song> songs, {int initialIndex = 0}) async {
    _mediaItems
      ..clear()
      ..addAll(songs.map((s) => s.toMediaItem()));

    queue.add(List<MediaItem>.unmodifiable(_mediaItems));

    if (songs.isEmpty) {
      _playlistSource = null;
      await _player.stop();
      return;
    }

    final safeIndex = initialIndex.clamp(0, songs.length - 1);
    _playlistSource = ConcatenatingAudioSource(
      useLazyPreparation: true,
      children: songs
          .map((s) => AudioSource.uri(s.playbackUri, tag: s.toMediaItem()))
          .toList(),
    );

    await _player.setAudioSource(
      _playlistSource!,
      initialIndex: safeIndex,
      initialPosition: Duration.zero,
    );

    if (safeIndex < _mediaItems.length) {
      mediaItem.add(_mediaItems[safeIndex]);
    }
  }

  /// Remove a single item from the active queue.
  Future<void> removeQueueItemAtIndex(int index) async {
    if (_playlistSource == null || index < 0 || index >= _mediaItems.length) {
      return;
    }
    _mediaItems.removeAt(index);
    await _playlistSource!.removeAt(index);
    queue.add(List<MediaItem>.unmodifiable(_mediaItems));
  }

  /// Reorder an item in the active queue.
  Future<void> reorderQueue(int oldIndex, int newIndex) async {
    if (_playlistSource == null ||
        oldIndex < 0 ||
        oldIndex >= _mediaItems.length ||
        newIndex < 0 ||
        newIndex >= _mediaItems.length ||
        oldIndex == newIndex) {
      return;
    }
    final item = _mediaItems.removeAt(oldIndex);
    _mediaItems.insert(newIndex, item);
    await _playlistSource!.move(oldIndex, newIndex);
    queue.add(List<MediaItem>.unmodifiable(_mediaItems));
  }

  /// Insert a song right after the currently playing track.
  Future<void> insertNext(Song song) async {
    if (_playlistSource == null) {
      await setPlaylist([song]);
      return;
    }
    final currentIdx = _player.currentIndex ?? -1;
    final insertAt = (currentIdx + 1).clamp(0, _mediaItems.length);
    final item = song.toMediaItem();
    _mediaItems.insert(insertAt, item);
    await _playlistSource!.insert(
      insertAt,
      AudioSource.uri(song.playbackUri, tag: item),
    );
    queue.add(List<MediaItem>.unmodifiable(_mediaItems));
  }

  @override
  Future<void> skipToQueueItem(int index) async {
    if (index < 0 || index >= _mediaItems.length) return;
    await _player.seek(Duration.zero, index: index);
  }

  @override
  Future<void> setShuffleMode(AudioServiceShuffleMode shuffleMode) async {
    final shuffleEnabled = shuffleMode == AudioServiceShuffleMode.all;
    if (_player.shuffleModeEnabled != shuffleEnabled) {
      if (shuffleEnabled) {
        await _player.shuffle();
      }
      await _player.setShuffleModeEnabled(shuffleEnabled);
    }
    playbackState.add(playbackState.value.copyWith(shuffleMode: shuffleMode));
  }

  @override
  Future<void> setRepeatMode(AudioServiceRepeatMode repeatMode) async {
    final loopMode = switch (repeatMode) {
      AudioServiceRepeatMode.all => LoopMode.all,
      AudioServiceRepeatMode.one => LoopMode.one,
      _ => LoopMode.off,
    };
    await _player.setLoopMode(loopMode);
    playbackState.add(playbackState.value.copyWith(repeatMode: repeatMode));
  }

  @override
  Future<void> setSpeed(double speed) async {
    await _player.setSpeed(speed.clamp(0.5, 2.0));
  }

  @override
  Future<void> play() => _player.play();

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> skipToNext() async {
    if (_mediaItems.isEmpty) return;
    if (_player.hasNext) {
      await _player.seekToNext();
    } else {
      await _player.seek(Duration.zero, index: 0);
    }
  }

  @override
  Future<void> skipToPrevious() async {
    if (_mediaItems.isEmpty) return;
    // Standard music player UX: restart current track if > 3 seconds in.
    if (_player.position > const Duration(seconds: 3)) {
      await _player.seek(Duration.zero);
      return;
    }
    if (_player.hasPrevious) {
      await _player.seekToPrevious();
    } else {
      await _player.seek(Duration.zero, index: _mediaItems.length - 1);
    }
  }

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> stop() async {
    await _player.stop();
    await super.stop();
  }

  @override
  Future<void> onTaskRemoved() async {
    if (!_player.playing) {
      await stop();
    }
  }

  Future<void> disposeHandler() async {
    await _interruptionSub?.cancel();
    await _noisySub?.cancel();
    await _player.dispose();
  }

  void _forwardState() {
    _player.playbackEventStream.listen(
      (event) => playbackState.add(_transformEvent(event)),
      onError: (Object e, StackTrace st) {
        debugPrint('Playback stream error: $e');
      },
    );

    _player.currentIndexStream.listen((index) {
      if (index != null && index >= 0 && index < _mediaItems.length) {
        mediaItem.add(_mediaItems[index]);
      }
    });
  }

  PlaybackState _transformEvent(PlaybackEvent event) {
    final playing = _player.playing;
    return PlaybackState(
      controls: [
        MediaControl.skipToPrevious,
        if (playing) MediaControl.pause else MediaControl.play,
        MediaControl.skipToNext,
      ],
      systemActions: const {
        MediaAction.seek,
        MediaAction.seekForward,
        MediaAction.seekBackward,
        MediaAction.skipToNext,
        MediaAction.skipToPrevious,
      },
      androidCompactActionIndices: const [0, 1, 2],
      playing: playing,
      processingState: const {
        ProcessingState.idle: AudioProcessingState.idle,
        ProcessingState.loading: AudioProcessingState.loading,
        ProcessingState.buffering: AudioProcessingState.buffering,
        ProcessingState.ready: AudioProcessingState.ready,
        ProcessingState.completed: AudioProcessingState.completed,
      }[_player.processingState]!,
      updatePosition: _player.position,
      bufferedPosition: _player.bufferedPosition,
      speed: _player.speed,
      queueIndex: event.currentIndex,
      shuffleMode: _player.shuffleModeEnabled
          ? AudioServiceShuffleMode.all
          : AudioServiceShuffleMode.none,
      repeatMode: const {
        LoopMode.off: AudioServiceRepeatMode.none,
        LoopMode.all: AudioServiceRepeatMode.all,
        LoopMode.one: AudioServiceRepeatMode.one,
      }[_player.loopMode]!,
    );
  }
}
