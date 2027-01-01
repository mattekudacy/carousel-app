import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/station.dart';
import '../services/ride_progress.dart';
import '../services/saved_trips.dart';
import '../services/simulated_ride.dart';
import '../services/station_provider.dart';
import '../widgets/choice_pill.dart';
import '../widgets/location_gate.dart';
import '../widgets/notification_gate.dart';
import '../widgets/readiness_checks.dart';
import '../widgets/station_picker.dart';
import '../widgets/theme_toggle.dart';
import 'active_ride_screen.dart';

/// Choose where to get off and how early to be alerted, then start the ride.
class SetAlarmScreen extends ConsumerStatefulWidget {
  final bool showSimulateRide;

  const SetAlarmScreen({super.key, this.showSimulateRide = simulateRideEnabled});

  @override
  ConsumerState<SetAlarmScreen> createState() => _SetAlarmScreenState();
}

class _SetAlarmScreenState extends ConsumerState<SetAlarmScreen> {
  bool _starting = false;

  void _selectTrip(Trip trip) {
    ref.read(selectedDirectionProvider.notifier).state = trip.direction;
    ref.read(selectedDestinationProvider.notifier).state = trip.station;
  }

  void _selectDirection(RouteDirection direction) {
    ref.read(selectedDirectionProvider.notifier).state = direction;
    // The line starts there, so it cannot be ridden to.
    final destination = ref.read(selectedDestinationProvider);
    if (destination?.getOrder(direction) == 1) {
      ref.read(selectedDestinationProvider.notifier).state = null;
    }
  }

  Future<void> _pickStation() async {
    final trip = await showStationPicker(
      context,
      title: 'Where do you get off?',
      direction: ref.read(selectedDirectionProvider),
      station: ref.read(selectedDestinationProvider),
    );
    if (trip != null && mounted) _selectTrip(trip);
  }

  Future<void> _editSavedTrip(SavedPlace place) async {
    final saved = ref.read(savedTripsProvider)[place];
    final trip = await showStationPicker(
      context,
      title: '${place.label} stop',
      direction: saved?.direction ?? ref.read(selectedDirectionProvider),
      station: saved?.station,
      chooseDirection: true,
    );
    if (trip == null || !mounted) return;
    _selectTrip(trip);
    await ref.read(savedTripsProvider.notifier).save(place, trip);
  }

  Future<void> _startRide({bool simulate = false}) async {
    if (_starting) return;
    _starting = true;
    try {
      if (!await ensureNotificationsAllowed(context, ref)) return;
      if (!mounted || !await ensureLocationAllowed(context, ref)) return;
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (context) => ActiveRideScreen(simulate: simulate),
        ),
      );
    } finally {
      _starting = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final direction = ref.watch(selectedDirectionProvider);
    final destination = ref.watch(selectedDestinationProvider);
    final savedTrips = ref.watch(savedTripsProvider);
    final ready = direction != null && destination != null;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _Header(),
                    const SizedBox(height: 16),
                    Card(
                      child: Column(
                        children: [
                          for (final place in SavedPlace.values) ...[
                            if (place.index > 0) const Divider(),
                            _SavedTripRow(
                              place: place,
                              trip: savedTrips[place],
                              selected:
                                  ready &&
                                  savedTrips[place] ==
                                      (
                                        direction: direction,
                                        station: destination,
                                      ),
                              onSelect: _selectTrip,
                              onEdit: () => _editSavedTrip(place),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const _SectionTitle('Direction'),
                    DirectionControl(
                      selected: direction,
                      onChanged: _selectDirection,
                    ),
                    const _SectionTitle('Your stop'),
                    _DestinationCard(
                      destination: destination,
                      onTap: direction == null ? null : _pickStation,
                    ),
                    const _SectionTitle('How early to alert you'),
                    const _NoticeCard(),
                    const _SectionTitle('Before you ride'),
                    const ReadinessChecks(),
                    const SizedBox(height: 12),
                    Text(
                      'Alerts arrive as normal notifications, so they follow '
                      'your phone’s sound settings.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (widget.showSimulateRide && ready) ...[
                      const SizedBox(height: 12),
                      TextButton.icon(
                        onPressed: () => _startRide(simulate: true),
                        icon: const Icon(Icons.play_circle_outline),
                        label: const Text('Simulate ride (test)'),
                      ),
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
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(48, 56),
                  ),
                  onPressed: ready ? _startRide : null,
                  child: Text(
                    direction == null
                        ? 'Choose a direction'
                        : destination == null
                        ? 'Choose your stop'
                        : 'Start ride to ${destination.name}',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        CircleAvatar(
          radius: 20,
          backgroundColor: theme.colorScheme.primary,
          foregroundColor: theme.colorScheme.onPrimary,
          child: const Icon(Icons.directions_bus, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text('Carousel', style: theme.textTheme.headlineSmall),
              ),
              Text(
                'PITX to Monumento',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const ThemeToggleButton(),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 8),
      child: Semantics(
        header: true,
        child: Text(text, style: Theme.of(context).textTheme.titleLarge),
      ),
    );
  }
}

class _SavedTripRow extends StatelessWidget {
  final SavedPlace place;
  final Trip? trip;
  final bool selected;
  final ValueChanged<Trip> onSelect;
  final VoidCallback onEdit;

  const _SavedTripRow({
    required this.place,
    required this.trip,
    required this.selected,
    required this.onSelect,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final trip = this.trip;

    return Row(
      children: [
        Expanded(
          child: Semantics(
            button: true,
            selected: selected,
            child: InkWell(
              onTap: trip == null ? onEdit : () => onSelect(trip),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 64),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        selected
                            ? Icons.check_circle
                            : switch (place) {
                              SavedPlace.home => Icons.home_outlined,
                              SavedPlace.work => Icons.work_outline,
                            },
                        color:
                            selected ? scheme.primary : scheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              trip == null
                                  ? 'Add ${place.label.toLowerCase()}'
                                  : '${place.label}: ${trip.station.name}',
                              style: theme.textTheme.titleMedium,
                            ),
                            Text(
                              trip == null
                                  ? 'Save a stop to pick it in one tap'
                                  : trip.direction.displayName,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (trip == null)
                        Icon(Icons.add, color: scheme.onSurfaceVariant),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        if (trip != null)
          IconButton(
            onPressed: onEdit,
            tooltip: 'Change ${place.label.toLowerCase()} stop',
            icon: const Icon(Icons.edit_outlined),
          ),
      ],
    );
  }
}

class _DestinationCard extends StatelessWidget {
  final Station? destination;
  final VoidCallback? onTap;

  const _DestinationCard({required this.destination, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final destination = this.destination;

    return Card(
      child: Semantics(
        button: true,
        enabled: onTap != null,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child:
                      destination == null
                          ? Text(
                            onTap == null
                                ? 'Choose a direction first'
                                : 'Choose a stop',
                            style: theme.textTheme.titleLarge?.copyWith(
                              color: onTap == null ? muted : null,
                            ),
                          )
                          : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                destination.name,
                                style: theme.textTheme.headlineMedium,
                              ),
                              Text(
                                stationHint(destination),
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: muted,
                                ),
                              ),
                            ],
                          ),
                ),
                const SizedBox(width: 12),
                Icon(Icons.expand_more, color: muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NoticeCard extends ConsumerWidget {
  const _NoticeCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final threshold = ref.watch(alertThresholdProvider);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${stopCount(threshold)} before',
              style: theme.textTheme.headlineSmall?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                for (var n = minAlertThreshold; n <= maxAlertThreshold; n++) ...[
                  if (n > minAlertThreshold) const SizedBox(width: 6),
                  Expanded(
                    child: ChoicePill(
                      selected: n == threshold,
                      semanticLabel: '${stopCount(n)} before',
                      onTap:
                          () =>
                              ref.read(alertThresholdProvider.notifier).set(n),
                      child: Text(
                        '$n',
                        style: TextStyle(
                          fontSize: theme.textTheme.titleMedium?.fontSize,
                          fontWeight: theme.textTheme.titleMedium?.fontWeight,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const _AlertPreview(),
          ],
        ),
      ),
    );
  }
}

/// Names the stop that sets off the first alert, from the real route order.
class _AlertPreview extends ConsumerWidget {
  const _AlertPreview();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final direction = ref.watch(selectedDirectionProvider);
    final destination = ref.watch(selectedDestinationProvider);
    final stations = ref.watch(stationsProvider).valueOrNull;
    if (direction == null || destination == null || stations == null) {
      return const SizedBox.shrink();
    }

    final route = routeOrder(direction, stations);
    final threshold = ref.watch(alertThresholdProvider);
    final index = alertStopIndex(
      destinationIndex: route.indexOf(destination),
      threshold: threshold,
    );

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Text.rich(
        index == null
            ? TextSpan(
              text:
                  '${destination.name} is less than ${stopCountUnbroken(threshold)} '
                  'from the start of the line, so the first alert comes as '
                  'soon as GPS finds you.',
            )
            : TextSpan(
              children: [
                const TextSpan(text: 'First alert as you leave '),
                TextSpan(
                  text: route[index].name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                TextSpan(
                  text:
                      ', ${stopCountUnbroken(threshold)} before ${destination.name}.',
                ),
              ],
            ),
        style: Theme.of(context).textTheme.bodyLarge,
      ),
    );
  }
}
