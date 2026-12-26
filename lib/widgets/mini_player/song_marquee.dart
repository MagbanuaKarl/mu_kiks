import 'package:flutter/material.dart';
import 'package:mu_kiks/widgets/common/marquee_text.dart';

class SongMarquee extends StatelessWidget {
  final String title;

  const SongMarquee({
    super.key,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    final style = (Theme.of(context).textTheme.titleSmall ?? const TextStyle())
        .copyWith(fontWeight: FontWeight.bold);

    return SizedBox(
      height: 22,
      child: MarqueeText(
        text: title,
        style: style,
      ),
    );
  }
}
