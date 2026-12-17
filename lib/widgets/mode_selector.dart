import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/analysis_result.dart';
import '../services/analysis_settings.dart';
import 'pd_ui.dart';

/// Sélecteur « Simulation locale / Modèle IA » (segments arrondis).
class ModeSelector extends StatelessWidget {
  final bool enabled;
  final ValueChanged<AnalysisMode>? onChanged;
  const ModeSelector({super.key, this.enabled = true, this.onChanged});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AnalysisSettings>();
    final scheme = Theme.of(context).colorScheme;
    Widget seg(AnalysisMode m, IconData icon, String label) {
      final on = settings.mode == m;
      return Expanded(
        child: Semantics(
          selected: on,
          button: true,
          child: Material(
            color: on ? pdCardColor(context) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              key: Key('mode-${m.name}'),
              borderRadius: BorderRadius.circular(12),
              onTap: !enabled || on
                  ? null
                  : () {
                      HapticFeedback.selectionClick();
                      settings.mode = m;
                      onChanged?.call(m);
                    },
              child: SizedBox(
                height: 34,
                child:
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(icon, size: 15, color: scheme.primary),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(label,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: scheme.primary)),
                  ),
                ]),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
          color: scheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(15)),
      child: Row(children: [
        seg(AnalysisMode.simulation, Icons.eco_outlined, 'Simulation locale'),
        const SizedBox(width: 4),
        seg(AnalysisMode.model, Icons.auto_awesome_outlined, 'Modèle IA'),
      ]),
    );
  }
}
