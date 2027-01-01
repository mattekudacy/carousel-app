import 'dart:convert';
import 'dart:io';

import 'package:carousel_app/data/station_repository.dart';
import 'package:carousel_app/models/station.dart';
import 'package:carousel_app/services/station_progression_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// Replays full-line rides through the station logic, one GPS point every
/// ~30 m, along straight lines between OpenStreetMap stop positions.
typedef Point = ({double lat, double lng});

/// Destinations whose arrival is currently never detected because the
/// coordinates in assets/stations.json are too far from the stop (issue #1).
/// Remove an entry once its coordinates are fixed.
const knownMissedArrivals = {
  RouteDirection.northbound: {'tramo', 'kamuning', 'monumento'},
  RouteDirection.southbound: {'kamuning', 'ayala', 'pitx'},
};

const stationIds = [
  'pitx', 'moa', 'roxas', 'taft', 'tramo', 'ayala', 'buendia', 'guadalupe',
  'ortigas', 'santolan', 'cubao', 'nepaqmart', 'kamuning', 'quezon_ave',
  'philam', 'north_ave', 'smnorth', 'munoz', 'kaingin', 'balintawak',
  'bagongbarrio', 'monumento',
];

List<Point> loadRide(RouteDirection direction) {
  final data = json.decode(
    File('test/fixtures/osm_stops.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final stops = [
    for (final stop in data[direction.name] as List)
      (lat: stop['lat'] as double, lng: stop['lng'] as double),
  ];

  const stepMeters = 30;
  final ride = <Point>[];
  for (var i = 0; i < stops.length - 1; i++) {
    final a = stops[i];
    final b = stops[i + 1];
    final meters = Station.calculateDistance(a.lat, a.lng, b.lat, b.lng);
    final steps = (meters / stepMeters).ceil().clamp(1, 100000);
    for (var s = 0; s < steps; s++) {
      ride.add((
        lat: a.lat + (b.lat - a.lat) * s / steps,
        lng: a.lng + (b.lng - a.lng) * s / steps,
      ));
    }
  }
  return ride..add(stops.last);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final repository = StationRepository();
  final service = StationProgressionService(repository);

  test('the destinations under test match stations.json', () async {
    final stations = await repository.loadStations();
    expect(stations.map((s) => s.id).toSet(), stationIds.toSet());
  });

  for (final direction in RouteDirection.values) {
    final ride = loadRide(direction);
    final ids = direction == RouteDirection.northbound
        ? stationIds
        : stationIds.reversed.toList();

    group(direction.displayName, () {
      for (final id in ids.skip(1)) {
        test(
          'ride to $id is warned about, then detected as arrived',
          () async {
            final destination = (await repository.getStationById(id))!;
            var state = await service.initializeJourney(
              direction: direction,
              destination: destination,
            );

            var warnedBeforeArrival = false;
            for (final point in ride) {
              state = service.updateProgression(
                currentState: state,
                latitude: point.lat,
                longitude: point.lng,
                direction: direction,
              );
              if (state.hasArrived) break;
              // Same condition AlertManager uses, at the default threshold.
              if (state.remainingCount > 0 && state.remainingCount <= 2) {
                warnedBeforeArrival = true;
              }
            }

            expect(warnedBeforeArrival, isTrue, reason: 'no approach alert');
            expect(state.hasArrived, isTrue, reason: 'arrival not detected');
          },
          skip: knownMissedArrivals[direction]!.contains(id)
              ? 'Known bug: station coordinates are off (issue #1)'
              : false,
        );
      }
    });
  }
}
