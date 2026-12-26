import 'package:flutter/material.dart';
import 'package:mu_kiks/models/song_model.dart';
import 'package:mu_kiks/widgets/common/album_artwork.dart';

class ProtrudingIcon extends StatelessWidget {
  final Song? song;

  const ProtrudingIcon({super.key, this.song});

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;

    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: accent.withValues(alpha: 0.15),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.35),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: song != null
          ? AlbumArtwork(song: song!, size: 52, borderRadius: 26, iconSize: 24)
          : Icon(Icons.music_note_rounded, color: accent, size: 26),
    );
  }
}
