import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mu_kiks/core/import.dart';
import 'package:mu_kiks/models/import.dart';
import 'package:mu_kiks/providers/import.dart';
import 'package:mu_kiks/views/home/collection_detail_screen.dart';
import 'package:mu_kiks/views/import.dart';

enum _BrowseTab { songs, albums, artists, folders }

class HomeScreen extends StatefulWidget {
  final List<Song> songs;
  final Future<void> Function()? onScanRequested;

  const HomeScreen({
    super.key,
    required this.songs,
    this.onScanRequested,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _searchQuery = '';
  String _sortType = 'time';
  _BrowseTab _activeTab = _BrowseTab.songs;
  late List<Song> _filteredSongs;

  @override
  void initState() {
    super.initState();
    _filteredSongs = _computeFilteredSorted(widget.songs);
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.songs != widget.songs) {
      _filteredSongs = _computeFilteredSorted(widget.songs);
    }
  }

  List<Song> _computeFilteredSorted(List<Song> source) {
    final lowerQuery = _searchQuery.trim().toLowerCase();
    final list = lowerQuery.isEmpty
        ? List<Song>.from(source)
        : source.where((song) {
            return song.title.toLowerCase().contains(lowerQuery) ||
                song.displayArtist.toLowerCase().contains(lowerQuery) ||
                song.displayAlbum.toLowerCase().contains(lowerQuery) ||
                song.displayFolder.toLowerCase().contains(lowerQuery);
          }).toList();

    if (_sortType == 'time') {
      list.sort((a, b) => b.dateAdded.compareTo(a.dateAdded));
    } else if (_sortType == 'name') {
      list.sort(
        (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
      );
    } else if (_sortType == 'timesPlayed') {
      list.sort((a, b) => b.playCount.compareTo(a.playCount));
    }
    return list;
  }

  void _filterSongs(String query) {
    setState(() {
      _searchQuery = query;
      _filteredSongs = _computeFilteredSorted(widget.songs);
    });
  }

  void _sortSongs(String sortType) {
    setState(() {
      _sortType = sortType;
      _filteredSongs = _computeFilteredSorted(widget.songs);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              HomeSearchBar(
                onSearch: _filterSongs,
                onScanRequested: widget.onScanRequested,
                onSettingsTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const SettingsScreen()),
                  );
                },
              ),
              const SizedBox(height: 14),
              const QuickActionsRow(),
              const SizedBox(height: 12),
              _buildBrowseTabs(context),
              const SizedBox(height: 10),
              if (_activeTab == _BrowseTab.songs) ...[
                PlaybackControlsRow(
                  onSortSelected: _sortSongs,
                  allSongs: _filteredSongs,
                ),
                const SizedBox(height: 10),
              ],
              Expanded(child: _buildActiveTabBody(context)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBrowseTabs(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _BrowseTab.values.map((tab) {
          final selected = _activeTab == tab;
          final label = switch (tab) {
            _BrowseTab.songs => 'Songs (${_filteredSongs.length})',
            _BrowseTab.albums => 'Albums',
            _BrowseTab.artists => 'Artists',
            _BrowseTab.folders => 'Folders',
          };
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(label),
              selected: selected,
              onSelected: (_) => setState(() => _activeTab = tab),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildActiveTabBody(BuildContext context) {
    switch (_activeTab) {
      case _BrowseTab.songs:
        return _buildSongsList(context);
      case _BrowseTab.albums:
        return _buildGroupedList(
          context,
          context.watch<SongProvider>().songsByAlbum,
          Icons.album_rounded,
          'No albums found.',
        );
      case _BrowseTab.artists:
        return _buildGroupedList(
          context,
          context.watch<SongProvider>().songsByArtist,
          Icons.person_rounded,
          'No artists found.',
        );
      case _BrowseTab.folders:
        return _buildGroupedList(
          context,
          context.watch<SongProvider>().songsByFolder,
          Icons.folder_rounded,
          'No folders found.',
        );
    }
  }

  Widget _buildSongsList(BuildContext context) {
    if (_filteredSongs.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.music_off_rounded, size: 48, color: Colors.grey),
            const SizedBox(height: 10),
            Text(
              AppStrings.noSongsFound,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (widget.onScanRequested != null) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: widget.onScanRequested,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Rescan Library'),
              ),
            ],
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        if (widget.onScanRequested != null) {
          await widget.onScanRequested!();
        }
      },
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: _filteredSongs.length,
        itemBuilder: (context, index) {
          final song = _filteredSongs[index];
          return SongTile(
            song: song,
            onTap: () async {
              final playerProvider = context.read<PlayerProvider>();
              await playerProvider.playFromPlaylist(
                _filteredSongs,
                startIndex: index,
              );
              if (context.mounted) {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const NowPlayingScreen()),
                );
              }
            },
          );
        },
      ),
    );
  }

  Widget _buildGroupedList(
    BuildContext context,
    Map<String, List<Song>> grouped,
    IconData icon,
    String emptyMessage,
  ) {
    final lowerQuery = _searchQuery.trim().toLowerCase();
    final entries = grouped.entries
        .where((e) =>
            lowerQuery.isEmpty || e.key.toLowerCase().contains(lowerQuery))
        .toList()
      ..sort((a, b) => a.key.toLowerCase().compareTo(b.key.toLowerCase()));

    if (entries.isEmpty) {
      return Center(child: Text(emptyMessage));
    }

    return ListView.separated(
      itemCount: entries.length,
      separatorBuilder: (_, __) => const SizedBox(height: 6),
      itemBuilder: (context, index) {
        final entry = entries[index];
        return Card(
          margin: EdgeInsets.zero,
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor:
                  Theme.of(context).colorScheme.primary.withValues(alpha: 0.15),
              child: Icon(icon, color: Theme.of(context).colorScheme.primary),
            ),
            title: Text(
              entry.key,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              '${entry.value.length} ${entry.value.length == 1 ? 'track' : 'tracks'}',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => CollectionDetailScreen(
                    title: entry.key,
                    subtitle:
                        '${entry.value.length} ${entry.value.length == 1 ? 'track' : 'tracks'}',
                    songs: entry.value,
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
