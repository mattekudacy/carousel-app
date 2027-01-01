import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/edge_case_handler.dart';

/// Every active warning, most severe first.
///
/// The "stationary" warning is left out because the ride screen already says
/// "Bus stopped, no ETA" in its main answer.
class EdgeCaseWarningsDisplay extends ConsumerWidget {
  const EdgeCaseWarningsDisplay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final warnings =
        ref
            .watch(activeWarningsProvider)
            .where((w) => w.type != EdgeCaseType.stationary)
            .toList()
          ..sort((a, b) => b.severity.index.compareTo(a.severity.index));

    return Column(
      children: [
        for (final warning in warnings)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _WarningCard(warning),
          ),
      ],
    );
  }
}

class _WarningCard extends ConsumerWidget {
  final EdgeCaseWarning warning;

  const _WarningCard(this.warning);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final (background, foreground) = switch (warning.severity) {
      WarningSeverity.critical => (
        scheme.errorContainer,
        scheme.onErrorContainer,
      ),
      WarningSeverity.warning => (
        scheme.secondaryContainer,
        scheme.onSecondaryContainer,
      ),
      WarningSeverity.info => (scheme.surfaceContainerHigh, scheme.onSurface),
    };

    return Semantics(
      container: true,
      liveRegion: true,
      child: Card(
        color: background,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
          child: Row(
            children: [
              Icon(_icon(warning.type), color: foreground),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      warning.title,
                      style: text.titleMedium?.copyWith(color: foreground),
                    ),
                    Text(
                      warning.message,
                      style: text.bodyMedium?.copyWith(color: foreground),
                    ),
                  ],
                ),
              ),
              if (warning.isDismissible)
                IconButton(
                  icon: Icon(Icons.close, color: foreground),
                  tooltip: 'Dismiss',
                  onPressed:
                      () => ref
                          .read(edgeCaseHandlerProvider.notifier)
                          .dismissWarning(warning.type),
                )
              else
                const SizedBox(width: 12),
            ],
          ),
        ),
      ),
    );
  }
}

IconData _icon(EdgeCaseType type) => switch (type) {
  EdgeCaseType.gpsLost => Icons.gps_off,
  EdgeCaseType.gpsWeakSignal => Icons.gps_not_fixed,
  EdgeCaseType.lowSpeed => Icons.traffic,
  EdgeCaseType.stationary => Icons.pause_circle_outline,
  EdgeCaseType.wrongDirection => Icons.wrong_location,
  EdgeCaseType.offRoute => Icons.alt_route,
  EdgeCaseType.noStationsNearby => Icons.location_off,
};
