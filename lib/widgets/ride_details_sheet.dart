import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/edge_case_handler.dart';
import '../services/eta_service.dart';
import '../services/location_tracking_service.dart';
import '../services/ride_progress.dart';

/// Raw readings, for checking how tracking is doing.
Future<void> showRideDetails(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => const _RideDetails(),
  );
}

class _RideDetails extends ConsumerWidget {
  const _RideDetails();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    // Cleared for each ride, unlike the tracking state's last update.
    final lastFix = ref.watch(edgeCaseHandlerProvider).lastGpsUpdate;
    final location =
        lastFix == null
            ? null
            : ref.watch(locationTrackingNotifierProvider).lastUpdate;
    final eta = ref.watch(etaResultProvider);
    final positionKnown = ref.watch(rideProgressProvider).position != null;

    final rows = {
      'Speed':
          location == null
              ? null
              : '${location.speedKmh.toStringAsFixed(0)} km/h',
      'GPS accuracy':
          location == null ? null : '${location.accuracy.toStringAsFixed(0)} m',
      'Last location':
          lastFix == null
              ? null
              : MaterialLocalizations.of(
                context,
              ).formatTimeOfDay(TimeOfDay.fromDateTime(lastFix)),
      'Distance left':
          positionKnown && eta.destination != null
              ? eta.distanceToDestFormatted
              : null,
    };

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text('Ride details', style: theme.textTheme.headlineMedium),
          ),
          const SizedBox(height: 8),
          for (final MapEntry(key: label, :value) in rows.entries)
            MergeSemantics(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 16,
                  children: [
                    Text(label, style: theme.textTheme.bodyLarge),
                    Text(
                      value ?? 'Not known yet',
                      style: theme.textTheme.titleMedium,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
