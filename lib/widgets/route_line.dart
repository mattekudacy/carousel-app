import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/ride_progress.dart';

/// The stops that matter on this ride, with the rest folded into "+N stops".
class RouteLine extends ConsumerWidget {
  const RouteLine({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final ride = ref.watch(rideProgressProvider);
    final alertStop = ref.watch(rideAlertStopProvider);
    final position = ride.position;
    final last = ride.stops.length - 1;

    final shown =
        {
            if (position != null) ...[position, position + 1],
            // Once the bus is past it, the alert stop is history.
            if (alertStop != null && alertStop >= (position ?? 0)) alertStop,
            last,
          }.where((i) => i <= last).toList()
          ..sort();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text('Along your ride', style: theme.textTheme.titleLarge),
            ),
            const SizedBox(height: 8),
            for (final (n, index) in shown.indexed) ...[
              if (n > 0 && index - shown[n - 1] > 1)
                _Row(
                  dot: null,
                  child: Text(
                    '+${stopCount(index - shown[n - 1] - 1)}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              MergeSemantics(
                child: _Row(
                  first: n == 0,
                  last: index == last,
                  dot:
                      index == last
                          ? scheme.primary
                          : index == position
                          ? scheme.onSurface
                          : index == alertStop
                          ? scheme.secondary
                          : scheme.outline,
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Text(
                        ride.stops[index].name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: index == last ? scheme.primary : null,
                        ),
                      ),
                      Wrap(
                        spacing: 4,
                        runSpacing: 4,
                        children: [
                          if (index == position)
                            _Tag(
                              ride.isAtStop ? 'Here now' : 'Just left',
                              scheme.surfaceContainerHighest,
                              scheme.onSurface,
                            ),
                          if (position != null && index == position + 1)
                            _Tag(
                              'Next',
                              scheme.surfaceContainerHighest,
                              scheme.onSurface,
                            ),
                          if (index == alertStop)
                            _Tag(
                              'First alert',
                              scheme.secondaryContainer,
                              scheme.onSecondaryContainer,
                            ),
                          if (index == last)
                            _Tag('Your stop', scheme.primary, scheme.onPrimary),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  /// Null for a row that stands for several stops.
  final Color? dot;
  final bool first;
  final bool last;
  final Widget child;

  const _Row({
    required this.dot,
    this.first = false,
    this.last = false,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final lineColor = Theme.of(context).colorScheme.outlineVariant;
    Widget line(bool visible) => Expanded(
      child: Container(width: 2, color: visible ? lineColor : null),
    );

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 16,
            child: Column(
              children: [
                line(!first),
                if (dot != null)
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: dot,
                      shape: BoxShape.circle,
                    ),
                  ),
                line(!last),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final String label;
  final Color background;
  final Color foreground;

  const _Tag(this.label, this.background, this.foreground);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        label,
        style: Theme.of(
          context,
        ).textTheme.labelMedium?.copyWith(color: foreground),
      ),
    );
  }
}
