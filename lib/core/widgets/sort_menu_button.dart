import 'package:flutter/material.dart';

class SortOption {
  const SortOption(this.value, this.label);
  final String value;
  final String label;
}

/// Reusable sort-order picker for list screens - a single sort icon that
/// opens a checked popup menu, so every list screen gets the same
/// interaction instead of a bespoke dropdown/segmented control each time.
class SortMenuButton extends StatelessWidget {
  const SortMenuButton({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final List<SortOption> options;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      icon: const Icon(Icons.sort),
      tooltip: 'Sort',
      onSelected: onSelected,
      itemBuilder: (context) => options
          .map(
            (o) => CheckedPopupMenuItem<String>(
              value: o.value,
              checked: o.value == selected,
              child: Text(o.label),
            ),
          )
          .toList(),
    );
  }
}
