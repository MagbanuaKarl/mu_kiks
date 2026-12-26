import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mu_kiks/models/song_model.dart';
import 'package:mu_kiks/providers/player_provider.dart';
import 'package:mu_kiks/views/import.dart';
import 'package:mu_kiks/widgets/mini_player/mini_player_controls.dart';
import 'package:mu_kiks/widgets/mini_player/player_container.dart';
import 'package:mu_kiks/widgets/mini_player/protruding_icon.dart';
import 'package:mu_kiks/widgets/mini_player/song_marquee.dart';

class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context) {
    final currentSong = context.select<PlayerProvider, Song?>(
      (p) => p.currentSong,
    );

    if (currentSong == null) return const SizedBox.shrink();

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const NowPlayingScreen()),
        );
      },
      onHorizontalDragEnd: (details) {
        final velocity = details.primaryVelocity ?? 0;
        final player = context.read<PlayerProvider>();
        if (velocity < -250) {
          player.skipNext();
        } else if (velocity > 250) {
          player.skipPrevious();
        }
      },
      child: PlayerContainer(
        protrudingIcon: ProtrudingIcon(song: currentSong),
        songMarquee: SongMarquee(title: currentSong.title),
        controls: const MiniPlayerControls(),
      ),
    );
  }
}
