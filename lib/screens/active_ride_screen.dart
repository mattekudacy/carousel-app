import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/station.dart';
import '../services/alert_manager.dart';
import '../services/edge_case_handler.dart';
import '../services/eta_service.dart';
import '../services/location_tracking_service.dart';
import '../services/ride_progress.dart';
import '../services/simulated_ride.dart';
import '../services/station_progression_service.dart';
import '../services/station_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/edge_case_warnings_display.dart';
import '../widgets/ride_details_sheet.dart';
import '../widgets/route_line.dart';

/// Follows the ride and answers one question: how long until my stop?
class ActiveRideScreen extends ConsumerStatefulWidget {
  /// Play a fake ride to the destination instead of using GPS.
  final bool simulate;

  const ActiveRideScreen({super.key, this.simulate = false});

  @override
  ConsumerState<ActiveRideScreen> createState() => _ActiveRideScreenState();
}

class _ActiveRideScreenState extends ConsumerState<ActiveRideScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _startRide());
  }

  Future<void> _startRide() async {
    final tracking = ref.read(locationTrackingNotifierProvider.notifier);
    tracking.stopTracking();

    // Nothing from the last ride may show up, or count, in this one.
    ref.read(alertManagerProvider.notifier).reset();
    ref.read(edgeCaseHandlerProvider.notifier).reset();
    ref.read(etaServiceProvider).clearHistory();
    ref.read(etaResultProvider.notifier).state = const ETAResult();
    await ref.read(stationProgressionProvider.notifier).initializeJourney();
    if (!mounted) return;

    await tracking.startTracking(
      simulatedRoute:
          widget.simulate
              ? buildRoute(ref.read(rideProgressProvider).stops)
              : null,
    );
  }

  void _endRide() {
    ref.read(locationTrackingNotifierProvider.notifier).stopTracking();
    ref.read(stationProgressionProvider.notifier).reset();
    Navigator.of(context).pop();
  }

  /// Alerts run as long as tracking does, so leaving early must ask first.
  Future<void> _confirmStop() async {
    final destination = ref.read(selectedDestinationProvider);
    final stop = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            scrollable: true,
            title: const Text('Stop this ride?'),
            content: Text(
              'You will not be alerted before '
              '${destination?.name ?? 'your stop'}.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Keep riding'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Stop ride'),
              ),
            ],
          ),
    );
    if (stop == true && mounted) _endRide();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ride = ref.watch(rideProgressProvider);
    final direction = ref.watch(selectedDirectionProvider);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        ride.hasArrived ? _endRide() : _confirmStop();
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              [
                                if (widget.simulate) 'Simulated ride',
                                if (direction != null) direction.displayName,
                              ].join(' · '),
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () => showRideDetails(context),
                            tooltip: 'Ride details',
                            icon: const Icon(Icons.info_outline),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const EdgeCaseWarningsDisplay(),
                      _Answer(onRetry: _startRide),
                      if (!ride.hasArrived && ride.stops.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        const RouteLine(),
                      ],
                    ],
                  ),
                ),
              ),
              const Divider(),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                child: SizedBox(
                  width: double.infinity,
                  child:
                      ride.hasArrived
                          ? FilledButton(
                            onPressed: _endRide,
                            child: const Text('Done'),
                          )
                          : OutlinedButton(
                            onPressed: _confirmStop,
                            child: const Text('Stop ride'),
                          ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The one large answer on the screen.
class _Answer extends ConsumerWidget {
  final VoidCallback onRetry;

  const _Answer({required this.onRetry});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final destination = ref.watch(selectedDestinationProvider);
    final ride = ref.watch(rideProgressProvider);
    final hasFix = ref.watch(edgeCaseHandlerProvider).lastGpsUpdate != null;
    final failed =
        ref.watch(locationTrackingNotifierProvider).error != null && !hasFix;
    final stopsLeft = ride.stopsLeft;

    final String headline;
    String? detail;
    Widget? secondLine;
    if (ride.hasArrived) {
      headline = 'You have arrived';
      detail = 'Time to get off.';
    } else if (failed) {
      headline = 'Not tracking';
      detail =
          'The ride could not be followed, so you will not be alerted. '
          'Check that location is on and allowed.';
    } else if (stopsLeft == null) {
      headline = 'Finding your position';
      detail =
          hasFix
              ? 'Your stops are counted from the first station you reach.'
              : 'Waiting for GPS. You cannot be alerted until it finds you.';
    } else {
      headline = '${stopCount(stopsLeft)} left';
      secondLine = const _EtaLine();
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          children: [
            Text(
              ride.hasArrived
                  ? destination?.name ?? ''
                  : 'Getting off at ${destination?.name ?? 'your stop'}',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Semantics(
              liveRegion: true,
              child: Text(
                headline,
                textAlign: TextAlign.center,
                style:
                    stopsLeft == null || ride.hasArrived || failed
                        ? theme.textTheme.displaySmall?.copyWith(
                          color:
                              ride.hasArrived
                                  ? StatusColors.of(context).success
                                  : failed
                                  ? scheme.error
                                  : null,
                        )
                        : theme.textTheme.displayMedium,
              ),
            ),
            if (secondLine != null) secondLine,
            if (detail != null) ...[
              const SizedBox(height: 8),
              Text(
                detail,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge,
              ),
            ],
            if (failed && !ride.hasArrived) ...[
              const SizedBox(height: 12),
              FilledButton(onPressed: onRetry, child: const Text('Try again')),
            ],
            if (!ride.hasArrived && !failed) ...[
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 16),
              const _AlertLine(),
            ],
          ],
        ),
      ),
    );
  }
}

class _EtaLine extends ConsumerWidget {
  const _EtaLine();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final eta = ref.watch(etaResultProvider);
    // A stale ETA would look as sure of itself as a fresh one.
    final locationIsOld = ref
        .watch(activeWarningsProvider)
        .any(
          (w) =>
              w.type == EdgeCaseType.gpsLost ||
              w.type == EdgeCaseType.gpsWeakSignal,
        );
    final minutes = eta.etaToDestination?.inMinutes;

    final String label;
    var known = false;
    if (locationIsOld) {
      label = 'No recent location, no ETA';
    } else if (eta.destination == null) {
      label = 'Working out the ETA';
    } else if (eta.isStationary) {
      label = 'Bus stopped, no ETA';
    } else if (minutes == null) {
      label = 'Working out the ETA';
    } else {
      known = true;
      label = minutes < 1 ? 'Under 1 min' : '~${eta.etaToDestFormatted}';
    }

    return Text(
      label,
      textAlign: TextAlign.center,
      semanticsLabel:
          known && minutes! >= 1 ? 'About ${eta.etaToDestFormatted}' : null,
      style:
          known
              ? theme.textTheme.displaySmall?.copyWith(
                color: theme.colorScheme.primary,
              )
              : theme.textTheme.titleLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
    );
  }
}

/// When the first alert comes, or that it has already been sent.
class _AlertLine extends ConsumerWidget {
  const _AlertLine();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final sent =
        ref.watch(alertManagerProvider).triggeredThresholds.isNotEmpty;
    final ride = ref.watch(rideProgressProvider);
    final alertStop = ref.watch(rideAlertStopProvider);
    final threshold = ref.watch(alertThresholdProvider);

    final String label;
    if (sent) {
      label = 'Alert sent. Your stop is close.';
    } else if (alertStop == null) {
      label = 'First alert as soon as GPS finds you';
    } else {
      label =
          'First alert as you leave ${ride.stops[alertStop].name}, '
          '${stopCountUnbroken(threshold)} before';
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          sent ? Icons.notifications_active : Icons.notifications_outlined,
          size: 20,
          color: theme.colorScheme.primary,
        ),
        const SizedBox(width: 8),
        Flexible(child: Text(label, style: theme.textTheme.bodyLarge)),
      ],
    );
  }
}
