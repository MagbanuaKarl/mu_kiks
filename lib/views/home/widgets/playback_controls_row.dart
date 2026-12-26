import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mu_kiks/models/import.dart';
import 'package:mu_kiks/providers/player_provider.dart';

class PlaybackControlsRow extends StatelessWidget {
  final void Function(String sortType) onSortSelected;
  final List<Song> allSongs;

  const PlaybackControlsRow({
    super.key,
    required this.onSortSelected,
    required this.allSongs,
  });

  void _showSortOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.access_time_rounded),
              title: const Text('Sort by Date Added'),
              onTap: () {
                Navigator.pop(context);
                onSortSelected('time');
              },
            ),
            ListTile(
              leading: const Icon(Icons.sort_by_alpha_rounded),
              title: const Text('Sort by Name'),
              onTap: () {
                Navigator.pop(context);
                onSortSelected('name');
              },
            ),
            ListTile(
              leading: const Icon(Icons.bar_chart_rounded),
              title: const Text('Sort by Most Played'),
              onTap: () {
                Navigator.pop(context);
                onSortSelected('timesPlayed');
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isShuffling = context.select<PlayerProvider, bool>(
      (p) => p.isShuffling,
    );
    final accent = Theme.of(context).colorScheme.primary;

    return Row(
      children: [
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: isShuffling ? Colors.green : accent,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(28),
            ),
          ),
          onPressed: () async {
            final player = context.read<PlayerProvider>();
            await player.toggleShuffle();
            if (player.currentSong == null && allSongs.isNotEmpty) {
              final randomIndex = Random().nextInt(allSongs.length);
              await player.playFromPlaylist(allSongs, startIndex: randomIndex);
            }
          },
          icon: const Icon(Icons.shuffle_rounded, size: 20),
          label: const Text('Shuffle playback'),
        ),
        const Spacer(),
        IconButton(
          icon: const Icon(Icons.sort_rounded),
          tooltip: 'Sort Songs',
          onPressed: () => _showSortOptions(context),
        ),
      ],
    );
  }
}
