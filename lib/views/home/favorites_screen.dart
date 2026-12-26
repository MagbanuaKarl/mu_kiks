import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mu_kiks/providers/player_provider.dart';
import 'package:mu_kiks/providers/song_provider.dart';
import 'package:mu_kiks/views/home/widgets/song_tile.dart';
import 'package:mu_kiks/views/now_playing/now_playing_screen.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final favorites = context.watch<SongProvider>().favoriteSongs;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Favorites'),
        centerTitle: true,
        actions: [
          if (favorites.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.play_arrow_rounded),
              tooltip: 'Play All',
              onPressed: () async {
                final player = context.read<PlayerProvider>();
                await player.playFromPlaylist(favorites, startIndex: 0);
                if (context.mounted) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const NowPlayingScreen()),
                  );
                }
              },
            ),
        ],
      ),
      body: favorites.isEmpty
          ? const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.star_border_rounded, size: 56, color: Colors.grey),
                  SizedBox(height: 12),
                  Text('No favorite songs yet.'),
                  SizedBox(height: 4),
                  Text(
                    'Tap the star on any track to save it here.',
                    style: TextStyle(color: Colors.grey, fontSize: 13),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: favorites.length,
              itemBuilder: (context, index) {
                final song = favorites[index];
                return SongTile(
                  song: song,
                  onTap: () async {
                    final player = context.read<PlayerProvider>();
                    await player.playFromPlaylist(favorites, startIndex: index);
                    if (context.mounted) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const NowPlayingScreen(),
                        ),
                      );
                    }
                  },
                );
              },
            ),
    );
  }
}
