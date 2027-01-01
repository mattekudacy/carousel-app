import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/station.dart';
import 'station_progression_service.dart';
import 'station_provider.dart';

/// Index of the stop whose departure sets off the first alert, or null when
/// the destination is so close to the start of the line that the alert comes
/// with the first location fix.
///
/// AlertManager alerts once `remaining <= threshold`, and a stop keeps counting
/// as remaining until the bus leaves it.
int? alertStopIndex({required int destinationIndex, required int threshold}) {
  final index = destinationIndex - threshold;
  return index < 0 ? null : index;
}

/// Where the rider is, in the only form the ride screen uses. Everything is
/// derived from the station records, so the facts on screen cannot disagree.
///
/// The records are used rather than [StationProgressionState.nextStation] and
/// `remainingCount`, which count from the terminal until the bus first reaches
/// a station, and `currentStation`, which is kept after the bus has left.
class RideProgress {
  /// Every stop from the start of the line to the destination.
  final List<Station> stops;

  /// Index of the stop the bus is at or last left. Null until the first
  /// station has been detected.
  final int? position;
  final bool isAtStop;
  final bool hasArrived;

  const RideProgress({
    this.stops = const [],
    this.position,
    this.isAtStop = false,
    this.hasArrived = false,
  });

  factory RideProgress.of(StationProgressionState state) {
    final records = state.stationRecords;
    final position = records.lastIndexWhere(
      (r) =>
          r.status == StationStatus.atStation ||
          r.status == StationStatus.passed ||
          r.status == StationStatus.skipped,
    );
    return RideProgress(
      stops: [for (final r in records) r.station],
      position: position < 0 ? null : position,
      isAtStop:
          position >= 0 && records[position].status == StationStatus.atStation,
      hasArrived: state.hasArrived,
    );
  }

  /// Stops still to go, counting the destination and not the current stop.
  int? get stopsLeft => position == null ? null : stops.length - 1 - position!;
}

final rideProgressProvider = Provider<RideProgress>(
  (ref) => RideProgress.of(ref.watch(stationProgressionProvider)),
);

/// The stop whose departure sets off the alert on the current ride.
final rideAlertStopProvider = Provider<int?>((ref) {
  final stops = ref.watch(rideProgressProvider).stops;
  return alertStopIndex(
    destinationIndex: stops.length - 1,
    threshold: ref.watch(alertThresholdProvider),
  );
});

String stopCount(int count) => count == 1 ? '1 stop' : '$count stops';

/// For use inside a sentence, where the number must stay next to its word.
String stopCountUnbroken(int count) =>
    stopCount(count).replaceAll(' ', '\u00A0');
