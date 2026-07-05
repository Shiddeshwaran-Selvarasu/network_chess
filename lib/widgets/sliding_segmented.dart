import 'package:flutter/material.dart';

/// A Material 3 segmented control.
///
/// Keeps the original widget's API (a map of value → label, the selected
/// value, and a change callback) but renders with [SegmentedButton] so it
/// matches the app's Material 3 design on every platform.
class SlidingSegmentedControl extends StatelessWidget {
  const SlidingSegmentedControl({
    super.key,
    required this.tabs,
    required this.selectIndex,
    required this.onValueChanged,
  });

  final Map<int, Widget> tabs;
  final int selectIndex;
  final Function(int?) onValueChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: SegmentedButton<int>(
        segments: [
          for (final entry in tabs.entries)
            ButtonSegment<int>(value: entry.key, label: entry.value),
        ],
        selected: {selectIndex},
        showSelectedIcon: false,
        onSelectionChanged: (selection) => onValueChanged(selection.first),
      ),
    );
  }
}
