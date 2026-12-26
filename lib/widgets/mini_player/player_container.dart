import 'package:flutter/material.dart';

class PlayerContainer extends StatelessWidget {
  final Widget protrudingIcon;
  final Widget songMarquee;
  final Widget controls;

  const PlayerContainer({
    super.key,
    required this.protrudingIcon,
    required this.songMarquee,
    required this.controls,
  });

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;

    return SafeArea(
      top: false,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: screenWidth,
            margin: const EdgeInsets.only(
              left: 28,
              right: 12,
              top: 12,
              bottom: 8,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.18),
                  blurRadius: 8,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: Row(
              children: [
                const SizedBox(width: 36),
                Expanded(child: songMarquee),
                const SizedBox(width: 6),
                controls,
              ],
            ),
          ),
          Positioned(
            left: 8,
            top: 0,
            bottom: 0,
            child: Align(
              alignment: Alignment.center,
              child: protrudingIcon,
            ),
          ),
        ],
      ),
    );
  }
}
