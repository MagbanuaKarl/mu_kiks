import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mu_kiks/providers/player_provider.dart';

class MiniPlayerControls extends StatelessWidget {
  const MiniPlayerControls({super.key});

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerProvider>();
    final accent = Theme.of(context).colorScheme.primary;

    final IconData loopIcon =
        player.isLoopingOne ? Icons.repeat_one_rounded : Icons.repeat_rounded;
    final Color loopColor =
        (player.isLooping || player.isLoopingOne) ? accent : Colors.grey;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: const Icon(Icons.skip_previous_rounded),
          tooltip: 'Previous',
          onPressed: player.skipPrevious,
        ),
        Stack(
          alignment: Alignment.center,
          children: [
            SizedBox(
              width: 36,
              height: 36,
              child: ValueListenableBuilder<Duration>(
                valueListenable: player.positionNotifier,
                builder: (_, __, ___) => CircularProgressIndicator(
                  value: player.progress,
                  strokeWidth: 2.5,
                  backgroundColor: Colors.grey.withValues(alpha: 0.25),
                  valueColor: AlwaysStoppedAnimation(accent),
                ),
              ),
            ),
            IconButton(
              padding: EdgeInsets.zero,
              iconSize: 20,
              tooltip: player.isPlaying ? 'Pause' : 'Play',
              icon: Icon(
                player.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
              ),
              onPressed: player.togglePlayPause,
            ),
          ],
        ),
        const SizedBox(width: 4),
        IconButton(
          icon: const Icon(Icons.skip_next_rounded),
          tooltip: 'Next',
          onPressed: player.skipNext,
        ),
        IconButton(
          icon: Icon(loopIcon, color: loopColor),
          onPressed: player.toggleLoop,
          tooltip: 'Repeat',
        ),
      ],
    );
  }
}
