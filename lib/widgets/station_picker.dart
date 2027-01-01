import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/station.dart';
import '../services/saved_trips.dart';
import '../services/station_provider.dart';
import 'choice_pill.dart';

/// Lets the rider pick a stop, listed in the order the bus reaches them.
///
/// With [chooseDirection] the sheet also asks for the direction, which a saved
/// trip needs.
Future<Trip?> showStationPicker(
  BuildContext context, {
  required String title,
  RouteDirection? direction,
  Station? station,
  bool chooseDirection = false,
}) {
  return showModalBottomSheet<Trip>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder:
        (context) => FractionallySizedBox(
          heightFactor: 0.9,
          child: _StationPicker(
            title: title,
            direction: direction,
            station: station,
            chooseDirection: chooseDirection,
          ),
        ),
  );
}

class _StationPicker extends ConsumerStatefulWidget {
  final String title;
  final RouteDirection? direction;
  final Station? station;
  final bool chooseDirection;

  const _StationPicker({
    required this.title,
    required this.direction,
    required this.station,
    required this.chooseDirection,
  });

  @override
  ConsumerState<_StationPicker> createState() => _StationPickerState();
}

class _StationPickerState extends ConsumerState<_StationPicker> {
  late RouteDirection? _direction = widget.direction;
  final _selectedKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    // Scrolling to the stop would hide the direction, which may be what needs
    // changing.
    if (widget.chooseDirection) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final selected = _selectedKey.currentContext;
      if (selected != null) Scrollable.ensureVisible(selected, alignment: 0.4);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final direction = _direction;
    final stations = ref.watch(stationsProvider);

    return ListView(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  widget.title,
                  style: theme.textTheme.headlineMedium,
                ),
              ),
              if (widget.chooseDirection) ...[
                const SizedBox(height: 16),
                DirectionControl(
                  selected: direction,
                  onChanged: (value) => setState(() => _direction = value),
                ),
              ],
              const SizedBox(height: 12),
              if (direction == null)
                Text(
                  'Choose a direction to see its stops.',
                  style: theme.textTheme.bodyLarge,
                ),
            ],
          ),
        ),
        if (direction != null)
          ...stations.when(
            data: (all) => _rows(destinationsFor(direction, all), direction),
            loading: () => [const Center(child: CircularProgressIndicator())],
            error:
                (_, _) => [
                  const Padding(
                    padding: EdgeInsets.all(20),
                    child: Text('The station list could not be loaded.'),
                  ),
                ],
          ),
        const SizedBox(height: 16),
      ],
    );
  }

  List<Widget> _rows(List<Station> stations, RouteDirection direction) {
    return [
      // A column builds every row, so the selected one can be scrolled to.
      Column(
        children: [
          for (final station in stations)
            _StationRow(
              key: station == widget.station ? _selectedKey : null,
              station: station,
              selected:
                  station == widget.station && direction == widget.direction,
              onTap:
                  () => Navigator.pop<Trip>(context, (
                    direction: direction,
                    station: station,
                  )),
            ),
        ],
      ),
    ];
  }
}

class _StationRow extends StatelessWidget {
  final Station station;
  final bool selected;
  final VoidCallback onTap;

  const _StationRow({
    super.key,
    required this.station,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 64),
          color: selected ? scheme.surfaceContainerHigh : null,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(station.name, style: theme.textTheme.titleLarge),
                    Text(
                      stationHint(station),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (selected) ...[
                const SizedBox(width: 12),
                Icon(Icons.check_circle, color: scheme.primary),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A second line that helps recognise a stop without repeating its name.
String stationHint(Station station) =>
    station.fullName.endsWith('Station')
        ? station.landmarks.take(2).join(', ')
        : station.fullName;
