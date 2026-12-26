import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mu_kiks/providers/player_provider.dart';
import 'package:mu_kiks/providers/song_provider.dart';
import 'package:mu_kiks/views/home/widgets/song_tile.dart';
import 'package:mu_kiks/views/now_playing/now_playing_screen.dart';

class RecentScreen extends StatelessWidget {
  const RecentScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final recents = context.watch<SongProvider>().recentSongs;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Recently Played'),
        centerTitle: true,
        actions: [
          if (recents.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.play_arrow_rounded),
              tooltip: 'Play All',
              onPressed: () async {
                final player = context.read<PlayerProvider>();
                await player.playFromPlaylist(recents, startIndex: 0);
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
      body: recents.isEmpty
          ? const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.history_rounded, size: 56, color: Colors.grey),
                  SizedBox(height: 12),
                  Text('No recently played songs yet.'),
                  SizedBox(height: 4),
                  Text(
                    'Tracks you listen to will appear here.',
                    style: TextStyle(color: Colors.grey, fontSize: 13),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: recents.length,
              itemBuilder: (context, index) {
                final song = recents[index];
                return SongTile(
                  song: song,
                  onTap: () async {
                    final player = context.read<PlayerProvider>();
                    await player.playFromPlaylist(recents, startIndex: index);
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
