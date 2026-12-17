import 'package:flutter/material.dart';

/// État vide illustré (maquette Figma « 16 · Historique vide »).
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// false quand l'état vide est déjà dans une liste qui défile.
  final bool scrollable;
  const EmptyState(
      {super.key,
      required this.icon,
      required this.title,
      required this.message,
      this.actionLabel,
      this.onAction,
      this.scrollable = true});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 128,
            height: 128,
            decoration: BoxDecoration(
                shape: BoxShape.circle, color: scheme.primaryContainer),
            child: Icon(icon, size: 56, color: scheme.onPrimaryContainer),
          ),
          const SizedBox(height: 16),
          Text(title,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall
                  ?.copyWith(fontSize: 24, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Text(message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                  fontSize: 13.5,
                  height: 1.45,
                  color: scheme.onSurfaceVariant)),
          if (actionLabel != null) ...[
            const SizedBox(height: 18),
            FilledButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.center_focus_strong_outlined, size: 19),
                label: Text(actionLabel!)),
          ],
        ],
      ),
    );
    return scrollable
        ? Center(child: SingleChildScrollView(child: content))
        : content;
  }
}
