import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/station_repository.dart';
import '../models/station.dart';

/// Provider for the station repository
final stationRepositoryProvider = Provider<StationRepository>((ref) {
  return StationRepository();
});

/// Provider for all stations
final stationsProvider = FutureProvider<List<Station>>((ref) async {
  final repository = ref.watch(stationRepositoryProvider);
  return repository.loadStations();
});

/// [stations] in the order the bus reaches them.
List<Station> routeOrder(RouteDirection direction, List<Station> stations) =>
    [...stations]
      ..sort((a, b) => a.getOrder(direction).compareTo(b.getOrder(direction)));

/// Stops one can ride to: every stop but the first, where the line starts.
List<Station> destinationsFor(
  RouteDirection direction,
  List<Station> stations,
) => routeOrder(direction, stations).skip(1).toList();

/// Provider for the selected travel direction
final selectedDirectionProvider = StateProvider<RouteDirection?>((ref) => null);

/// Provider for the selected destination station
final selectedDestinationProvider = StateProvider<Station?>((ref) => null);

/// Provider for the current/boarding station (optional, for future use)
final currentStationProvider = StateProvider<Station?>((ref) => null);

/// Alert threshold (stations before destination to trigger alert), remembered
/// between trips. Default: 2 stations, Range: 1-5
class AlertThresholdNotifier extends StateNotifier<int> {
  static const _key = 'alert_threshold';
  bool _changed = false;

  AlertThresholdNotifier() : super(defaultAlertThreshold) {
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getInt(_key);
      // A choice made while this was loading wins.
      if (saved == null || _changed || !mounted) return;
      state = saved.clamp(minAlertThreshold, maxAlertThreshold);
    } catch (e) {
      debugPrint('Could not load the alert threshold: $e');
    }
  }

  Future<void> set(int threshold) async {
    _changed = true;
    state = threshold.clamp(minAlertThreshold, maxAlertThreshold);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_key, state);
  }
}

final alertThresholdProvider =
    StateNotifierProvider<AlertThresholdNotifier, int>(
      (ref) => AlertThresholdNotifier(),
    );

/// Constants for alert threshold validation
const int minAlertThreshold = 1;
const int maxAlertThreshold = 5;
const int defaultAlertThreshold = 2;
