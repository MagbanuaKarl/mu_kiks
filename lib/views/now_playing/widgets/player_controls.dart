import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mu_kiks/providers/import.dart';

class PlayerControls extends StatelessWidget {
  const PlayerControls({super.key});

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerProvider>();
    final accent = Theme.of(context).colorScheme.primary;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        IconButton(
          icon: Icon(
            Icons.shuffle_rounded,
            color: player.isShuffling ? accent : Colors.grey,
          ),
          tooltip: 'Shuffle',
          onPressed: player.toggleShuffle,
        ),
        IconButton(
          icon: const Icon(Icons.skip_previous_rounded),
          iconSize: 38,
          tooltip: 'Previous',
          onPressed: player.skipPrevious,
        ),
        IconButton(
          icon: Icon(
            player.isPlaying
                ? Icons.pause_circle_filled_rounded
                : Icons.play_circle_filled_rounded,
          ),
          iconSize: 64,
          color: accent,
          tooltip: player.isPlaying ? 'Pause' : 'Play',
          onPressed: player.togglePlayPause,
        ),
        IconButton(
          icon: const Icon(Icons.skip_next_rounded),
          iconSize: 38,
          tooltip: 'Next',
          onPressed: player.skipNext,
        ),
        IconButton(
          icon: Icon(
            player.isLoopingOne ? Icons.repeat_one_rounded : Icons.repeat_rounded,
            color: (player.isLooping || player.isLoopingOne)
                ? accent
                : Colors.grey,
          ),
          tooltip: 'Repeat',
          onPressed: player.toggleLoop,
        ),
      ],
    );
  }
}
