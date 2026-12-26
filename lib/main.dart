import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'config/theme.dart';
import 'core/utils/permission_utils.dart';
import 'providers/import.dart';
import 'services/import.dart';
import 'views/import.dart';
import 'widgets/mini_player/import.dart';

late final AudioHandler _audioHandler;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  _audioHandler = await initAudioService();
  runApp(MuKiksApp(audioHandler: _audioHandler));
}

class MuKiksApp extends StatelessWidget {
  final AudioHandler audioHandler;

  const MuKiksApp({super.key, required this.audioHandler});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()..loadTheme()),
        ChangeNotifierProvider(create: (_) => SongProvider()),
        ChangeNotifierProvider(create: (_) => PlaylistProvider()),
        ChangeNotifierProxyProvider<SongProvider, PlayerProvider>(
          create: (_) => PlayerProvider(audioHandler),
          update: (_, songProvider, playerProvider) {
            final player = playerProvider ?? PlayerProvider(audioHandler);
            player.onSongPlayed = songProvider.recordSongPlayed;
            return player;
          },
        ),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, _) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            title: 'MuKiks',
            theme: buildAppTheme(themeProvider.mode, themeProvider.accentColor),
            home: const HomeInitializer(),
          );
        },
      ),
    );
  }
}

class HomeInitializer extends StatefulWidget {
  const HomeInitializer({super.key});

  @override
  State<HomeInitializer> createState() => _HomeInitializerState();
}

class _HomeInitializerState extends State<HomeInitializer> {
  bool _loading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initialize());
  }

  Future<void> _initialize() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    final songProvider = context.read<SongProvider>();
    final playlistProvider = context.read<PlaylistProvider>();
    final playerProvider = context.read<PlayerProvider>();

    try {
      await songProvider.loadPreferences();
      await songProvider.scanSongs();
      await AppPreferences.setFirstLaunchDone();
      await playlistProvider.loadPlaylists();
      if (!songProvider.permissionDenied) {
        await playerProvider.restoreSession(songProvider.songs);
      }

      if (!mounted) return;
      setState(() {
        _loading = false;
      });
    } catch (e, stack) {
      debugPrint('Error during initialization: $e\n$stack');
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Failed to initialize MuKiks.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final songProvider = context.watch<SongProvider>();

    if (_loading) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Indexing your music library...'),
            ],
          ),
        ),
      );
    }

    if (_errorMessage != null) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  size: 56,
                  color: Colors.redAccent,
                ),
                const SizedBox(height: 12),
                Text(
                  _errorMessage!,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: _initialize,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (songProvider.permissionDenied) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.library_music_rounded,
                  size: 72,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(height: 16),
                Text(
                  'Audio Access Needed',
                  style: Theme.of(context).textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                const Text(
                  'MuKiks needs permission to read your local audio files. '
                  'We never move, modify, or upload your music.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: _initialize,
                  icon: const Icon(Icons.lock_open_rounded),
                  label: const Text('Grant Permission'),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => PermissionUtils.openSettings(),
                  child: const Text('Open App Settings'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      body: HomeScreen(
        songs: songProvider.songs,
        onScanRequested: () => songProvider.scanSongs(),
      ),
      bottomNavigationBar: const MiniPlayer(),
    );
  }
}
