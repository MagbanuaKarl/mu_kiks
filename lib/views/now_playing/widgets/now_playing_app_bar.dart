import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mu_kiks/models/song_model.dart';
import 'package:mu_kiks/providers/player_provider.dart';
import 'package:mu_kiks/views/settings/playlist/widgets/add_to_playlist_dialog.dart';
import 'package:mu_kiks/widgets/common/sleep_timer_sheet.dart';

class NowPlayingAppBar extends StatelessWidget {
  final Song song;
  final VoidCallback onBack;
  final VoidCallback onSleepTimerTap;

  const NowPlayingAppBar({
    super.key,
    required this.song,
    required this.onBack,
    required this.onSleepTimerTap,
  });

  void _showSpeedSheet(BuildContext context) {
    final player = context.read<PlayerProvider>();
    const speeds = [0.75, 1.0, 1.25, 1.5, 2.0];
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: speeds.map((s) {
            final selected = (player.playbackSpeed - s).abs() < 0.05;
            return ListTile(
              title: Text('${s}x'),
              trailing: selected ? const Icon(Icons.check_rounded) : null,
              onTap: () {
                player.setPlaybackSpeed(s);
                Navigator.pop(context);
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  void _showOptionsSheet(BuildContext context) {
    final player = context.read<PlayerProvider>();
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.bedtime_outlined),
                title: const Text('Sleep Timer'),
                onTap: () {
                  Navigator.pop(sheetCtx);
                  showSleepTimerSheet(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.speed_rounded),
                title: Text(
                  'Playback Speed (${player.playbackSpeed.toStringAsFixed(2)}x)',
                ),
                onTap: () {
                  Navigator.pop(sheetCtx);
                  _showSpeedSheet(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.playlist_add_rounded),
                title: const Text('Add to Playlist'),
                onTap: () {
                  Navigator.pop(sheetCtx);
                  showDialog(
                    context: context,
                    builder: (_) => AddToPlaylistDialog(song: song),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.remove_circle_outline_rounded),
                title: const Text('Remove from Queue'),
                onTap: () {
                  Navigator.pop(sheetCtx);
                  final idx = player.currentQueueIndex;
                  if (idx >= 0) {
                    player.removeFromQueue(idx);
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasTimer = context.select<PlayerProvider, bool>(
      (p) => p.hasSleepTimer,
    );
    final accent = Theme.of(context).colorScheme.primary;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        IconButton(
          icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 30),
          tooltip: 'Back',
          onPressed: onBack,
        ),
        Text(
          'Now Playing',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
        Row(
          children: [
            IconButton(
              icon: Icon(
                Icons.bedtime_outlined,
                color: hasTimer ? accent : null,
              ),
              tooltip: 'Sleep Timer',
              onPressed: onSleepTimerTap,
            ),
            IconButton(
              icon: const Icon(Icons.more_vert_rounded),
              tooltip: 'More options',
              onPressed: () => _showOptionsSheet(context),
            ),
          ],
        ),
      ],
    );
  }
}
