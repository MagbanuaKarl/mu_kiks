import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mu_kiks/providers/player_provider.dart';
import 'package:mu_kiks/providers/song_provider.dart';
import 'package:mu_kiks/providers/theme_provider.dart';
import 'package:mu_kiks/widgets/common/sleep_timer_sheet.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final songProvider = context.watch<SongProvider>();
    final playerProvider = context.watch<PlayerProvider>();
    final themeProvider = context.watch<ThemeProvider>();
    final accent = Theme.of(context).colorScheme.primary;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: [
          // --- Library Section ---
          const _SectionHeader('Library'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.refresh_rounded),
                  title: const Text('Rescan Music Library'),
                  subtitle: Text(
                    songProvider.isScanning
                        ? 'Scanning device...'
                        : '${songProvider.songs.length} visible (${songProvider.totalDiscoveredCount} total indexed)',
                  ),
                  trailing: songProvider.isScanning
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : null,
                  onTap: songProvider.isScanning
                      ? null
                      : () => songProvider.scanSongs(),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.filter_list_rounded),
                  title: const Text('Minimum Track Duration'),
                  subtitle: Text(
                    songProvider.minDurationSeconds == 0
                        ? 'Show all audio files'
                        : 'Hide clips shorter than ${songProvider.minDurationSeconds}s',
                  ),
                  trailing: DropdownButton<int>(
                    value: songProvider.minDurationSeconds,
                    underline: const SizedBox.shrink(),
                    items: const [
                      DropdownMenuItem(value: 0, child: Text('Off')),
                      DropdownMenuItem(value: 15, child: Text('15s')),
                      DropdownMenuItem(value: 30, child: Text('30s')),
                      DropdownMenuItem(value: 60, child: Text('60s')),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        songProvider.setMinDurationSeconds(val);
                      }
                    },
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.folder_off_outlined),
                  title: const Text('Excluded Folders'),
                  subtitle: Text(
                    '${songProvider.excludedFolders.length} folder(s) hidden',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _showFolderFilterDialog(context, songProvider),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // --- Playback Section ---
          const _SectionHeader('Playback'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.speed_rounded),
                  title: const Text('Playback Speed'),
                  subtitle: Text(
                    '${playerProvider.playbackSpeed.toStringAsFixed(2)}x',
                  ),
                  trailing: DropdownButton<double>(
                    value: _nearestSpeed(playerProvider.playbackSpeed),
                    underline: const SizedBox.shrink(),
                    items: const [
                      DropdownMenuItem(value: 0.75, child: Text('0.75x')),
                      DropdownMenuItem(value: 1.0, child: Text('1.0x')),
                      DropdownMenuItem(value: 1.25, child: Text('1.25x')),
                      DropdownMenuItem(value: 1.5, child: Text('1.5x')),
                      DropdownMenuItem(value: 2.0, child: Text('2.0x')),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        playerProvider.setPlaybackSpeed(val);
                      }
                    },
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.bedtime_outlined),
                  title: const Text('Sleep Timer'),
                  subtitle: Text(_sleepTimerSummary(playerProvider)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => showSleepTimerSheet(context),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // --- Appearance Section ---
          const _SectionHeader('Appearance'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Theme Mode',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 10),
                  SegmentedButton<AppThemeMode>(
                    segments: const [
                      ButtonSegment(
                        value: AppThemeMode.dark,
                        label: Text('Dark'),
                        icon: Icon(Icons.dark_mode_outlined, size: 16),
                      ),
                      ButtonSegment(
                        value: AppThemeMode.amoled,
                        label: Text('AMOLED'),
                        icon: Icon(Icons.contrast, size: 16),
                      ),
                      ButtonSegment(
                        value: AppThemeMode.light,
                        label: Text('Light'),
                        icon: Icon(Icons.light_mode_outlined, size: 16),
                      ),
                    ],
                    selected: {themeProvider.mode},
                    onSelectionChanged: (selection) {
                      themeProvider.setThemeMode(selection.first);
                    },
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Accent Color',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: ThemeProvider.presetAccents.map((color) {
                      final isSelected =
                          color.toARGB32() == themeProvider.accentColor.toARGB32();
                      return GestureDetector(
                        onTap: () => themeProvider.setAccentColor(color),
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                            border: isSelected
                                ? Border.all(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurface,
                                    width: 2.5,
                                  )
                                : null,
                          ),
                          child: isSelected
                              ? const Icon(
                                  Icons.check,
                                  color: Colors.white,
                                  size: 18,
                                )
                              : null,
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),

          // --- About Section ---
          const _SectionHeader('About'),
          Card(
            child: ListTile(
              leading: Icon(Icons.music_note_rounded, color: accent),
              title: const Text('MuKiks Music Player'),
              subtitle: const Text(
                'v1.0.0 • 100% Free, Offline & Ad-Free\nNon-destructive MediaStore library indexing',
              ),
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  double _nearestSpeed(double speed) {
    const allowed = [0.75, 1.0, 1.25, 1.5, 2.0];
    return allowed.reduce(
      (a, b) => (a - speed).abs() < (b - speed).abs() ? a : b,
    );
  }

  String _sleepTimerSummary(PlayerProvider player) {
    if (player.sleepAfterCurrentTrack) return 'Stop after current track';
    final rem = player.sleepTimerRemaining;
    if (rem != null) {
      final m = rem.inMinutes;
      final s = rem.inSeconds.remainder(60).toString().padLeft(2, '0');
      return '$m:$s remaining';
    }
    return 'Off';
  }

  void _showFolderFilterDialog(BuildContext context, SongProvider provider) {
    showDialog(
      context: context,
      builder: (_) => Consumer<SongProvider>(
        builder: (context, sp, __) {
          final folders = <String>{
            ...sp.allDiscoveredFolders,
            ...sp.excludedFolders,
          }.toList()
            ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

          return AlertDialog(
            title: const Text('Exclude Folders'),
            content: SizedBox(
              width: double.maxFinite,
              child: folders.isEmpty
                  ? const Text('No folders discovered yet.')
                  : ListView.builder(
                      shrinkWrap: true,
                      itemCount: folders.length,
                      itemBuilder: (context, index) {
                        final folder = folders[index];
                        final excluded = sp.isFolderExcluded(folder);
                        return CheckboxListTile(
                          title: Text(folder),
                          value: excluded,
                          onChanged: (_) => sp.toggleFolderExcluded(folder),
                        );
                      },
                    ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Done'),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title.toUpperCase(),
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.1,
            ),
      ),
    );
  }
}
