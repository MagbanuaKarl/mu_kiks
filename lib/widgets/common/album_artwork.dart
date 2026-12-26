import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:mu_kiks/models/song_model.dart';
import 'package:mu_kiks/services/music_scanner.dart';

class AlbumArtwork extends StatefulWidget {
  final Song song;
  final double size;
  final double borderRadius;
  final double iconSize;

  const AlbumArtwork({
    super.key,
    required this.song,
    this.size = 48,
    this.borderRadius = 10,
    this.iconSize = 24,
  });

  @override
  State<AlbumArtwork> createState() => _AlbumArtworkState();
}

class _AlbumArtworkState extends State<AlbumArtwork> {
  Future<Uint8List?>? _artFuture;

  @override
  void initState() {
    super.initState();
    _loadArt();
  }

  @override
  void didUpdateWidget(covariant AlbumArtwork oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.song.id != widget.song.id ||
        oldWidget.song.albumId != widget.song.albumId) {
      _loadArt();
    }
  }

  void _loadArt() {
    if (widget.song.hasArtwork) {
      _artFuture = MusicScanner.getAlbumArt(widget.song);
    } else {
      _artFuture = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final surface = Theme.of(context).colorScheme.surfaceContainerHighest;

    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.borderRadius),
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: _artFuture == null
            ? _placeholder(surface, accent)
            : FutureBuilder<Uint8List?>(
                future: _artFuture,
                builder: (context, snapshot) {
                  final bytes = snapshot.data;
                  if (bytes != null && bytes.isNotEmpty) {
                    return Image.memory(
                      bytes,
                      fit: BoxFit.cover,
                      gaplessPlayback: true,
                      errorBuilder: (_, __, ___) =>
                          _placeholder(surface, accent),
                    );
                  }
                  return _placeholder(surface, accent);
                },
              ),
      ),
    );
  }

  Widget _placeholder(Color surface, Color accent) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accent.withValues(alpha: 0.25),
            surface,
          ],
        ),
      ),
      child: Icon(
        Icons.music_note_rounded,
        size: widget.iconSize,
        color: accent,
      ),
    );
  }
}
