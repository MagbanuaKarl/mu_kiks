import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mu_kiks/providers/player_provider.dart';

void showSleepTimerSheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => const _SleepTimerSheet(),
  );
}

class _SleepTimerSheet extends StatelessWidget {
  const _SleepTimerSheet();

  String _formatRemaining(Duration d) {
    final m = d.inMinutes;
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s remaining';
  }

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerProvider>();
    final presets = [15, 30, 45, 60];

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.bedtime_outlined),
                const SizedBox(width: 10),
                Text(
                  'Sleep Timer',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const Spacer(),
                if (player.hasSleepTimer)
                  TextButton(
                    onPressed: () {
                      player.cancelSleepTimer();
                      Navigator.pop(context);
                    },
                    child: const Text('Turn Off'),
                  ),
              ],
            ),
            if (player.sleepTimerRemaining != null)
              Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 8),
                child: Text(
                  _formatRemaining(player.sleepTimerRemaining!),
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              )
            else if (player.sleepAfterCurrentTrack)
              Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 8),
                child: Text(
                  'Will pause after current track',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            const SizedBox(height: 8),
            ...presets.map(
              (minutes) => ListTile(
                leading: const Icon(Icons.timer_outlined),
                title: Text('$minutes minutes'),
                onTap: () {
                  player.setSleepTimer(Duration(minutes: minutes));
                  Navigator.pop(context);
                },
              ),
            ),
            ListTile(
              leading: const Icon(Icons.music_off_outlined),
              title: const Text('End of current track'),
              onTap: () {
                player.setSleepAfterCurrentTrack();
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }
}
