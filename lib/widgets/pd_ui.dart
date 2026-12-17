import 'package:flutter/material.dart';

import '../models/leaf_category.dart';

/// Composants communs, alignés sur la maquette Figma « Design v2 »
/// (barre supérieure 54 px, cartes blanches arrondies 20, pastilles 15…).

/// Couleur des cartes (blanc en clair, vert nuit en sombre).
Color pdCardColor(BuildContext context) =>
    Theme.of(context).cardTheme.color ?? Colors.white;

bool _isDark(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark;

/// Barre supérieure : bouton retour rond (facultatif), titre, actions.
class PdTopBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final bool back;
  final List<Widget> actions;
  const PdTopBar(
      {super.key,
      required this.title,
      this.back = false,
      this.actions = const []});

  @override
  Size get preferredSize => const Size.fromHeight(54);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.scaffoldBackgroundColor,
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 54,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                if (back) ...[
                  PdRoundButton(
                    icon: Icons.arrow_back,
                    tooltip: 'Retour',
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(title,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                            fontSize: 17, fontWeight: FontWeight.w600)),
                  ),
                ),
                for (final a in actions) ...[const SizedBox(width: 8), a],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Bouton rond 38 px (fond carte), icône 19 px.
class PdRoundButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final double size;
  final Color? background;
  const PdRoundButton(
      {super.key,
      required this.icon,
      required this.tooltip,
      required this.onPressed,
      this.size = 38,
      this.background});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: background ?? pdCardColor(context),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: size,
            height: size,
            child: Icon(icon,
                size: size / 2,
                color: onPressed == null
                    ? scheme.onSurface.withValues(alpha: 0.38)
                    : scheme.onSurface),
          ),
        ),
      ),
    );
  }
}

/// Carte blanche arrondie (20) avec ombre douce.
class PdCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final bool shadow;
  final VoidCallback? onTap;
  final double radius;
  const PdCard(
      {super.key,
      required this.child,
      this.padding = const EdgeInsets.all(14),
      this.color,
      this.shadow = true,
      this.onTap,
      this.radius = 20});

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    final content = Padding(padding: padding, child: child);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: r,
        boxShadow: shadow && color == null && !_isDark(context)
            ? const [
                BoxShadow(
                    color: Color(0x0F18291E),
                    blurRadius: 12,
                    offset: Offset(0, 4)),
              ]
            : const [],
      ),
      child: Material(
        color: color ?? pdCardColor(context),
        borderRadius: r,
        clipBehavior: Clip.antiAlias,
        child: onTap == null ? content : InkWell(onTap: onTap, child: content),
      ),
    );
  }
}

/// Carte verte claire (repère, explication).
class PdTintCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  const PdTintCard(
      {super.key,
      required this.child,
      this.padding = const EdgeInsets.all(14)});

  @override
  Widget build(BuildContext context) => PdCard(
      color: Theme.of(context).colorScheme.primaryContainer,
      shadow: false,
      padding: padding,
      child: DefaultTextStyle.merge(
          style: TextStyle(
              color: Theme.of(context).colorScheme.onPrimaryContainer),
          child: child));
}

/// Pastille de filtre : sélectionnée = vert forêt / texte blanc.
class PdPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;
  const PdPill(
      {super.key,
      required this.label,
      this.selected = false,
      this.onTap,
      this.icon});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = selected ? scheme.onPrimary : scheme.primary;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? scheme.primary : pdCardColor(context),
        borderRadius: BorderRadius.circular(15),
        child: InkWell(
          borderRadius: BorderRadius.circular(15),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (icon != null) ...[
                Icon(icon, size: 14, color: fg),
                const SizedBox(width: 5),
              ],
              Flexible(
                child: Text(label,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w600, color: fg)),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Pastille de catégorie (couleurs de la maquette).
class CategoryPill extends StatelessWidget {
  final LeafCategory category;
  final String? text;
  const CategoryPill({super.key, required this.category, this.text});

  @override
  Widget build(BuildContext context) {
    final dark = _isDark(context);
    final bg =
        dark ? category.color.withValues(alpha: 0.28) : category.container;
    final fg = dark
        ? Color.lerp(category.color, Colors.white, 0.6)!
        : category.onContainer;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(15)),
      child: Text(text ?? category.label,
          style:
              TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: fg)),
    );
  }
}

/// Étiquette posée sur une photo (« SIMULATION LOCALE », « MODÈLE IA »…).
class PdTag extends StatelessWidget {
  final String text;
  final Color background;
  final Color foreground;
  final IconData? icon;
  const PdTag(
      {super.key,
      required this.text,
      required this.background,
      required this.foreground,
      this.icon});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
            color: background, borderRadius: BorderRadius.circular(15)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: foreground),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(text,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.4,
                    color: foreground)),
          ),
        ]),
      );
}

/// Rappel pédagogique sable (icône info + texte).
class PdNotice extends StatelessWidget {
  final String text;
  final IconData icon;
  const PdNotice(
      {super.key, required this.text, this.icon = Icons.info_outline});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
          color: scheme.tertiaryContainer,
          borderRadius: BorderRadius.circular(16)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 18, color: scheme.onTertiaryContainer),
        const SizedBox(width: 9),
        Expanded(
          child: Text(text,
              style: TextStyle(
                  fontSize: 12.5,
                  height: 1.35,
                  fontWeight: FontWeight.w500,
                  color: scheme.onTertiaryContainer)),
        ),
      ]),
    );
  }
}

/// Titre d’écran (25 Bold) + sous-titre (12).
class PdHeading extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Key? subtitleKey;
  const PdHeading(
      {super.key, required this.title, this.subtitle, this.subtitleKey});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title,
          style: theme.textTheme.headlineSmall?.copyWith(
              fontSize: 25, fontWeight: FontWeight.w700, height: 1.2)),
      if (subtitle != null) ...[
        const SizedBox(height: 3),
        Text(subtitle!,
            key: subtitleKey,
            style: theme.textTheme.bodySmall
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
      ],
    ]);
  }
}

/// Libellé de section en capitales (« AUJOURD’HUI », « APPARENCE »…).
class PdSectionLabel extends StatelessWidget {
  final String text;
  const PdSectionLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Text(text.toUpperCase(),
      style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.8,
          color: Theme.of(context).colorScheme.onSurfaceVariant));
}

/// Carré d’icône arrondi (fond vert clair).
class PdIconBox extends StatelessWidget {
  final IconData icon;
  final double size;
  final double radius;
  final Color? background;
  final Color? foreground;
  const PdIconBox(
      {super.key,
      required this.icon,
      this.size = 38,
      this.radius = 13,
      this.background,
      this.foreground});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
          color: background ?? scheme.primaryContainer,
          borderRadius: BorderRadius.circular(radius)),
      child: Icon(icon,
          size: size * 0.52, color: foreground ?? scheme.onPrimaryContainer),
    );
  }
}

/// Zone d’action fixe en bas d’écran (bouton principal).
class PdBottomAction extends StatelessWidget {
  final Widget child;
  final bool white;
  const PdBottomAction({super.key, required this.child, this.white = false});

  @override
  Widget build(BuildContext context) => Material(
        color: white
            ? pdCardColor(context)
            : Theme.of(context).scaffoldBackgroundColor,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
            child: SizedBox(width: double.infinity, child: child),
          ),
        ),
      );
}

/// Barre de score (piste vert pâle, remplissage vert forêt), animée.
class PdScoreRow extends StatelessWidget {
  final String label;
  final double value;
  const PdScoreRow({super.key, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final v = value.clamp(0.0, 1.0);
    final fg = scheme.onPrimaryContainer;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(
            child: Text(label,
                style: TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w600, color: fg))),
        Text('${(v * 100).round()} %',
            style: TextStyle(
                fontSize: 16, fontWeight: FontWeight.w700, color: fg)),
      ]),
      const SizedBox(height: 6),
      TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: v),
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        builder: (_, x, __) => ClipRRect(
          borderRadius: BorderRadius.circular(5),
          child: LinearProgressIndicator(
            value: x,
            minHeight: 6,
            color: scheme.primary,
            backgroundColor: _isDark(context)
                ? scheme.primary.withValues(alpha: 0.2)
                : const Color(0xFFC7DBC1),
          ),
        ),
      ),
    ]);
  }
}

/// Logo de l'application (feuille + loupe), coins arrondis inclus dans l'image.
class PdLogo extends StatelessWidget {
  final double size;
  final bool shadow;
  const PdLogo({super.key, this.size = 38, this.shadow = false});

  static const asset = 'assets/images/logo.png';

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: shadow
            ? BoxDecoration(
                borderRadius: BorderRadius.circular(size * 0.28),
                boxShadow: const [
                  BoxShadow(
                      color: Color(0x40000000),
                      blurRadius: 30,
                      offset: Offset(0, 10)),
                ],
              )
            : null,
        child: Image.asset(asset,
            gaplessPlayback: true,
            width: size,
            height: size,
            filterQuality: FilterQuality.medium,
            semanticLabel: 'Logo PlantDoctor AI'),
      );
}
