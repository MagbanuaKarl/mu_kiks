import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mu_kiks/providers/import.dart';

class DurationSlider extends StatefulWidget {
  const DurationSlider({super.key});

  /// Formats [duration] as MM:SS, or H:MM:SS when >= 1 hour.
  static String formatDuration(Duration duration) {
    final safe = duration.isNegative ? Duration.zero : duration;
    final hours = safe.inHours;
    final minutes = safe.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = safe.inSeconds.remainder(60).toString().padLeft(2, '0');
    if (hours > 0) {
      return '$hours:$minutes:$seconds';
    }
    return '$minutes:$seconds';
  }

  @override
  State<DurationSlider> createState() => _DurationSliderState();
}

class _DurationSliderState extends State<DurationSlider> {
  bool _isDragging = false;
  double _dragValue = 0.0;

  @override
  Widget build(BuildContext context) {
    final player = context.read<PlayerProvider>();
    final accent = Theme.of(context).colorScheme.primary;

    return ValueListenableBuilder<Duration>(
      valueListenable: player.durationNotifier,
      builder: (context, total, _) {
        return ValueListenableBuilder<Duration>(
          valueListenable: player.positionNotifier,
          builder: (context, position, _) {
            final isValid = total > Duration.zero;
            final maxMs = isValid ? total.inMilliseconds.toDouble() : 1.0;
            final currentValue = _isDragging
                ? _dragValue
                : (isValid ? position.inMilliseconds.toDouble() : 0.0);

            return Column(
              children: [
                const SizedBox(height: 4),
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 3.5,
                    thumbShape:
                        const RoundSliderThumbShape(enabledThumbRadius: 6.5),
                    overlayShape:
                        const RoundSliderOverlayShape(overlayRadius: 14.0),
                    activeTrackColor: accent,
                    inactiveTrackColor: Colors.grey.withValues(alpha: 0.35),
                    thumbColor: accent,
                    overlayColor: accent.withValues(alpha: 0.2),
                  ),
                  child: Slider(
                    value: isValid ? currentValue.clamp(0.0, maxMs) : 0.0,
                    max: maxMs,
                    onChangeStart: isValid
                        ? (value) {
                            setState(() {
                              _isDragging = true;
                              _dragValue = value;
                            });
                          }
                        : null,
                    onChanged: isValid
                        ? (value) {
                            setState(() {
                              _dragValue = value;
                            });
                          }
                        : null,
                    onChangeEnd: isValid
                        ? (value) async {
                            setState(() {
                              _isDragging = false;
                            });
                            await player.seek(
                              Duration(milliseconds: value.round()),
                            );
                          }
                        : null,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        DurationSlider.formatDuration(
                          _isDragging
                              ? Duration(milliseconds: _dragValue.round())
                              : position,
                        ),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      Text(
                        DurationSlider.formatDuration(total),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
