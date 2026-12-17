import 'package:flutter/material.dart';

import 'pd_ui.dart';

/// Boîte de dialogue de modification de note (possède son propre contrôleur,
/// libéré quand la boîte disparaît vraiment, après l'animation).
class EditNotesDialog extends StatefulWidget {
  final String initial;
  final String subtitle;
  const EditNotesDialog(
      {super.key, required this.initial, required this.subtitle});

  @override
  State<EditNotesDialog> createState() => EditNotesDialogState();
}

class EditNotesDialogState extends State<EditNotesDialog> {
  static const _max = 300;
  late final TextEditingController _controller =
      TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Dialog(
      backgroundColor: pdCardColor(context),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20),
      child: Padding(
        padding: const EdgeInsets.all(19),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PdIconBox(icon: Icons.edit_outlined, size: 40, radius: 14),
            const SizedBox(height: 13),
            Text('Modifier la note',
                style: theme.textTheme.headlineSmall
                    ?.copyWith(fontSize: 22, fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Text(widget.subtitle,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: scheme.onSurfaceVariant)),
            const SizedBox(height: 13),
            TextField(
              key: const Key('edit-notes-field'),
              controller: _controller,
              maxLines: 4,
              minLines: 3,
              maxLength: _max,
              autofocus: true,
              style: const TextStyle(fontSize: 13.5),
              buildCounter: (_,
                      {required currentLength,
                      required isFocused,
                      maxLength}) =>
                  Text('$currentLength / $_max caractères',
                      style: TextStyle(
                          fontSize: 11.5, color: scheme.onSurfaceVariant)),
              decoration: InputDecoration(
                filled: true,
                fillColor: theme.scaffoldBackgroundColor,
                contentPadding: const EdgeInsets.all(12),
                enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFB9D1B4))),
                focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: scheme.primary, width: 1.5)),
              ),
            ),
            const SizedBox(height: 13),
            Row(children: [
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                      backgroundColor: scheme.primaryContainer,
                      foregroundColor: scheme.onPrimaryContainer),
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Annuler'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  key: const Key('confirm-edit'),
                  onPressed: () => Navigator.pop(context, _controller.text),
                  child: const Text('Enregistrer'),
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }
}
