import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mu_kiks/providers/player_provider.dart';
import 'package:mu_kiks/widgets/common/album_artwork.dart';

void showQueueBottomSheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => const DraggableScrollableSheet(
      initialChildSize: 0.65,
      minChildSize: 0.4,
      maxChildSize: 0.9,
      expand: false,
      builder: _buildQueueContent,
    ),
  );
}

Widget _buildQueueContent(
  BuildContext context,
  ScrollController scrollController,
) {
  return Consumer<PlayerProvider>(
    builder: (context, player, _) {
      final queue = player.playlist;
      final currentId = player.currentSong?.id;
      final accent = Theme.of(context).colorScheme.primary;

      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Row(
              children: [
                Text(
                  'Playing Queue',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const Spacer(),
                Text(
                  '${queue.length} tracks',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: queue.isEmpty
                ? const Center(child: Text('Queue is empty'))
                : ReorderableListView.builder(
                    scrollController: scrollController,
                    itemCount: queue.length,
                    onReorder: (oldIndex, newIndex) {
                      player.reorderQueue(oldIndex, newIndex);
                    },
                    itemBuilder: (context, index) {
                      final song = queue[index];
                      final isCurrent = song.id == currentId;

                      return ListTile(
                        key: ValueKey('${song.id}_$index'),
                        leading: AlbumArtwork(
                          song: song,
                          size: 44,
                          borderRadius: 8,
                        ),
                        title: Text(
                          song.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight:
                                isCurrent ? FontWeight.bold : FontWeight.normal,
                            color: isCurrent ? accent : null,
                          ),
                        ),
                        subtitle: Text(
                          song.displayArtist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.close, size: 18),
                              tooltip: 'Remove from queue',
                              onPressed: () => player.removeFromQueue(index),
                            ),
                            const Icon(Icons.drag_handle, size: 20),
                          ],
                        ),
                        onTap: () => player.jumpToQueueIndex(index),
                      );
                    },
                  ),
          ),
        ],
      );
    },
  );
}
