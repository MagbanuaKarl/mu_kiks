import 'package:flutter/material.dart';

class HomeSearchBar extends StatelessWidget {
  final ValueChanged<String> onSearch;
  final VoidCallback? onScanRequested;
  final VoidCallback? onSettingsTap;

  const HomeSearchBar({
    super.key,
    required this.onSearch,
    this.onScanRequested,
    this.onSettingsTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            decoration: InputDecoration(
              hintText: 'Search songs, artists, albums...',
              filled: true,
              fillColor: Theme.of(context).cardColor,
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: onScanRequested != null
                  ? IconButton(
                      icon: const Icon(Icons.refresh_rounded),
                      tooltip: 'Rescan library',
                      onPressed: onScanRequested,
                    )
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(28),
                borderSide: BorderSide.none,
              ),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 18, vertical: 0),
            ),
            onChanged: onSearch,
          ),
        ),
        if (onSettingsTap != null) ...[
          const SizedBox(width: 6),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Settings',
            onPressed: onSettingsTap,
          ),
        ],
      ],
    );
  }
}
