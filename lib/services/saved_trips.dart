import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/station_repository.dart';
import '../models/station.dart';
import 'station_provider.dart';

typedef Trip = ({RouteDirection direction, Station station});

enum SavedPlace {
  home('Home'),
  work('Work');

  final String label;
  const SavedPlace(this.label);
}

/// The rider's Home and Work trips, kept on the phone.
class SavedTripsNotifier extends StateNotifier<Map<SavedPlace, Trip>> {
  final StationRepository _repository;
  final _changed = <SavedPlace>{};

  SavedTripsNotifier(this._repository) : super(const {}) {
    _load();
  }

  static String _key(SavedPlace place) => 'saved_trip_${place.name}';

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final loaded = <SavedPlace, Trip>{};
      for (final place in SavedPlace.values) {
        final trip = await _decode(prefs.getString(_key(place)));
        if (trip != null) loaded[place] = trip;
      }
      if (!mounted) return;
      // Trips saved while this was loading win.
      loaded.removeWhere((place, _) => _changed.contains(place));
      state = {...state, ...loaded};
    } catch (e) {
      debugPrint('Could not load saved trips: $e');
    }
  }

  /// Null when nothing usable is stored, e.g. a station no longer on the line.
  Future<Trip?> _decode(String? stored) async {
    if (stored == null) return null;
    try {
      final data = json.decode(stored) as Map<String, dynamic>;
      final station = await _repository.getStationById(
        data['station'] as String,
      );
      if (station == null) return null;
      return (
        direction: RouteDirection.values.byName(data['direction'] as String),
        station: station,
      );
    } catch (e) {
      debugPrint('Ignoring an unreadable saved trip: $e');
      return null;
    }
  }

  Future<void> save(SavedPlace place, Trip trip) async {
    _changed.add(place);
    state = {...state, place: trip};
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key(place),
      json.encode({
        'direction': trip.direction.name,
        'station': trip.station.id,
      }),
    );
  }
}

final savedTripsProvider =
    StateNotifierProvider<SavedTripsNotifier, Map<SavedPlace, Trip>>(
      (ref) => SavedTripsNotifier(ref.watch(stationRepositoryProvider)),
    );
