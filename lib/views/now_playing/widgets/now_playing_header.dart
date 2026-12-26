import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mu_kiks/models/song_model.dart';
import 'package:mu_kiks/providers/song_provider.dart';
import 'package:mu_kiks/views/now_playing/widgets/queue_bottom_sheet.dart';

class NowPlayingHeader extends StatelessWidget {
  final Song song;

  const NowPlayingHeader({super.key, required this.song});

  @override
  Widget build(BuildContext context) {
    final isFav = context.select<SongProvider, bool>(
      (sp) => sp.isFavorite(song.id),
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                song.title,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                '${song.displayArtist} • ${song.displayAlbum}',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.color
                          ?.withValues(alpha: 0.8),
                    ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        IconButton(
          icon: Icon(
            isFav ? Icons.star_rounded : Icons.star_border_rounded,
            color: isFav ? Colors.amberAccent : null,
          ),
          tooltip: isFav ? 'Remove from Favorites' : 'Add to Favorites',
          onPressed: () => context.read<SongProvider>().toggleFavorite(song),
        ),
        IconButton(
          icon: const Icon(Icons.queue_music_rounded),
          tooltip: 'Playing Queue',
          onPressed: () => showQueueBottomSheet(context),
        ),
      ],
    );
  }
}
