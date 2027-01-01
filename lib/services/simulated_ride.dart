import 'package:geolocator/geolocator.dart';
import '../models/station.dart';

/// Shows the "Simulate ride" button. On in the test APK built by CI, off by
/// default so it never reaches a store build by accident.
const bool simulateRideEnabled = bool.fromEnvironment('SIMULATE_RIDE');

const Duration simulationTick = Duration(seconds: 1);
const int simulationStartTicks = 20; // time to lock the phone
const double simulationStepMeters = 60;

typedef RidePoint = ({double lat, double lng});

/// Straight lines between [stations], one point every [simulationStepMeters].
///
/// Uses the app's own coordinates, so it tests the alarm and not whether
/// those coordinates are right.
List<RidePoint> buildRoute(List<Station> stations) {
  final route = <RidePoint>[];
  for (var i = 0; i < stations.length - 1; i++) {
    final a = stations[i];
    final b = stations[i + 1];
    final steps = (a.distanceTo(b) / simulationStepMeters).ceil();
    for (var s = 0; s < steps; s++) {
      route.add((
        lat: a.lat + (b.lat - a.lat) * s / steps,
        lng: a.lng + (b.lng - a.lng) * s / steps,
      ));
    }
  }
  if (stations.isNotEmpty) {
    route.add((lat: stations.last.lat, lng: stations.last.lng));
  }
  return route;
}

Position simulatedPosition(
  RidePoint point, {
  required bool moving,
  required DateTime at,
}) {
  return Position(
    latitude: point.lat,
    longitude: point.lng,
    timestamp: at,
    accuracy: 5,
    altitude: 0,
    altitudeAccuracy: 0,
    heading: 0,
    headingAccuracy: 0,
    speed: moving ? simulationStepMeters / simulationTick.inSeconds : 0,
    speedAccuracy: 0,
  );
}
