import 'package:flutter/material.dart';
import '../models/station.dart';

/// One option out of a small set, at least 48dp high.
class ChoicePill extends StatelessWidget {
  final bool selected;
  final VoidCallback onTap;
  final String? semanticLabel;
  final Widget child;

  const ChoicePill({
    super.key,
    required this.selected,
    required this.onTap,
    this.semanticLabel,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final foreground = selected ? scheme.onPrimary : scheme.onSurface;

    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: semanticLabel,
      excludeSemantics: semanticLabel != null,
      onTap: semanticLabel != null ? onTap : null,
      child: Material(
        color: selected ? scheme.primary : scheme.surfaceContainerLow,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
          side: BorderSide(color: selected ? scheme.primary : scheme.outline),
        ),
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Center(
              heightFactor: 1,
              child: DefaultTextStyle.merge(
                style: TextStyle(color: foreground),
                child: IconTheme.merge(
                  data: IconThemeData(color: foreground, size: 20),
                  child: child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Northbound or Southbound. Stacks the two when large text needs the width.
class DirectionControl extends StatelessWidget {
  final RouteDirection? selected;
  final ValueChanged<RouteDirection> onChanged;

  const DirectionControl({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final pills = [
      for (final direction in RouteDirection.values)
        ChoicePill(
          selected: selected == direction,
          onTap: () => onChanged(direction),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  direction.displayName,
                  textAlign: TextAlign.center,
                  // Size only: the colour comes from the pill.
                  style: TextStyle(
                    fontSize: text.titleMedium?.fontSize,
                    fontWeight: text.titleMedium?.fontWeight,
                  ),
                ),
                Text(
                  direction == RouteDirection.northbound
                      ? 'to Monumento'
                      : 'to PITX',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
    ];

    if (MediaQuery.textScalerOf(context).scale(16) > 22) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [pills[0], const SizedBox(height: 8), pills[1]],
      );
    }
    return Row(
      children: [
        Expanded(child: pills[0]),
        const SizedBox(width: 8),
        Expanded(child: pills[1]),
      ],
    );
  }
}
