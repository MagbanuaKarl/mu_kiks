import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mu_kiks/providers/player_provider.dart';
import 'package:mu_kiks/views/import.dart';
import 'package:mu_kiks/widgets/common/album_artwork.dart';
import 'package:mu_kiks/widgets/common/sleep_timer_sheet.dart';

class NowPlayingScreen extends StatelessWidget {
  const NowPlayingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;

    return Scaffold(
      body: Consumer<PlayerProvider>(
        builder: (context, player, _) {
          final song = player.currentSong;

          if (song == null) {
            return Scaffold(
              appBar: AppBar(),
              body: const Center(
                child: Text('No song is currently playing.'),
              ),
            );
          }

          return Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  accent.withValues(alpha: 0.22),
                  Theme.of(context).scaffoldBackgroundColor,
                ],
                stops: const [0.0, 0.55],
              ),
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20.0,
                  vertical: 12.0,
                ),
                child: Column(
                  children: [
                    NowPlayingAppBar(
                      song: song,
                      onBack: () => Navigator.pop(context),
                      onSleepTimerTap: () => showSleepTimerSheet(context),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onHorizontalDragEnd: (details) {
                        final velocity = details.primaryVelocity ?? 0;
                        if (velocity < -250) {
                          player.skipNext();
                        } else if (velocity > 250) {
                          player.skipPrevious();
                        }
                      },
                      child: Hero(
                        tag: 'now_playing_art',
                        child: AlbumArtwork(
                          song: song,
                          size: 270,
                          borderRadius: 24,
                          iconSize: 96,
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),
                    NowPlayingHeader(song: song),
                    const SizedBox(height: 22),
                    const DurationSlider(),
                    const SizedBox(height: 22),
                    const PlayerControls(),
                    const Spacer(),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
