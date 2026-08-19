import 'package:flutter/material.dart';

enum StatusTone { neutral, positive, warning, negative }

/// Small colored badge for status labels (active/inactive, paid/due,
/// graded/submitted, overdue, ...) so every screen renders status the same
/// way instead of ad-hoc Text/Chip combinations.
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.label, this.tone = StatusTone.neutral});

  final String label;
  final StatusTone tone;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final (Color background, Color foreground) = switch (tone) {
      StatusTone.positive => (colorScheme.primaryContainer, colorScheme.onPrimaryContainer),
      StatusTone.warning => (colorScheme.tertiaryContainer, colorScheme.onTertiaryContainer),
      StatusTone.negative => (colorScheme.errorContainer, colorScheme.onErrorContainer),
      StatusTone.neutral => (colorScheme.surfaceContainerHighest, colorScheme.onSurfaceVariant),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: foreground,
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}
