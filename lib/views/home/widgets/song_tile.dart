import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mu_kiks/models/import.dart';
import 'package:mu_kiks/providers/player_provider.dart';
import 'package:mu_kiks/providers/song_provider.dart';
import 'package:mu_kiks/views/import.dart';
import 'package:mu_kiks/widgets/common/album_artwork.dart';

class SongTile extends StatelessWidget {
  final Song song;
  final VoidCallback? onTap;

  const SongTile({
    super.key,
    required this.song,
    this.onTap,
  });

  String _formatDuration(Duration d) {
    if (d <= Duration.zero) return '';
    final hours = d.inHours;
    final mins = d.inMinutes.remainder(60);
    final secs = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    if (hours > 0) {
      return '$hours:${mins.toString().padLeft(2, '0')}:$secs';
    }
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    final currentSongId = context.select<PlayerProvider, String?>(
      (p) => p.currentSong?.id,
    );
    final isCurrent = currentSongId == song.id;
    final accent = Theme.of(context).colorScheme.primary;
    final durationLabel = _formatDuration(song.duration);

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
          child: Row(
            children: [
              AlbumArtwork(song: song, size: 46, borderRadius: 10),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      song.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: isCurrent ? accent : null,
                          ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      durationLabel.isNotEmpty
                          ? '${song.displayArtist} • $durationLabel'
                          : song.displayArtist,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.more_vert_rounded, size: 20),
                tooltip: 'Song options',
                onPressed: () {
                  showModalBottomSheet(
                    context: context,
                    showDragHandle: true,
                    shape: const RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.vertical(top: Radius.circular(16)),
                    ),
                    builder: (_) => _buildOptionsSheet(context),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOptionsSheet(BuildContext context) {
    final songProvider = context.read<SongProvider>();
    final isFav = songProvider.isFavorite(song.id);

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.queue_play_next_rounded),
            title: const Text('Play Next'),
            onTap: () {
              Navigator.pop(context);
              context.read<PlayerProvider>().playNextInQueue(song);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Queued "${song.title}" next')),
              );
            },
          ),
          ListTile(
            leading: Icon(
              isFav ? Icons.star_rounded : Icons.star_border_rounded,
              color: isFav ? Colors.amber : null,
            ),
            title:
                Text(isFav ? 'Remove from Favorites' : 'Add to Favorites'),
            onTap: () {
              Navigator.pop(context);
              songProvider.toggleFavorite(song);
            },
          ),
          ListTile(
            leading: const Icon(Icons.playlist_add_rounded),
            title: const Text('Add to Playlist'),
            onTap: () {
              Navigator.pop(context);
              showDialog(
                context: context,
                builder: (_) => AddToPlaylistDialog(song: song),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.info_outline_rounded),
            title: const Text('Track Details'),
            onTap: () {
              Navigator.pop(context);
              showDialog(
                context: context,
                builder: (_) => AlertDialog(
                  title: Text(song.title),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Artist: ${song.displayArtist}'),
                      Text('Album: ${song.displayAlbum}'),
                      Text('Folder: ${song.displayFolder}'),
                      Text('Duration: ${_formatDuration(song.duration)}'),
                      Text('Plays: ${song.playCount}'),
                      const SizedBox(height: 8),
                      Text(
                        song.path,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Close'),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
