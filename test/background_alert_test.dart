import 'dart:async';

import 'package:carousel_app/models/station.dart';
import 'package:carousel_app/services/location_tracking_service.dart';
import 'package:carousel_app/services/notification_service.dart';
import 'package:carousel_app/services/simulated_ride.dart';
import 'package:carousel_app/services/station_progression_service.dart';
import 'package:carousel_app/services/station_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _RecordingNotifications extends Fake implements NotificationService {
  final sent = <String>[];

  @override
  Future<void> showStationAlert({
    required String stationName,
    required int stationsAway,
    String? eta,
  }) async {
    sent.add('$stationsAway away');
  }

  @override
  Future<void> showArrivalNotification({required String stationName}) async {
    sent.add('arrived');
  }
}

class _FakeTracking extends LocationTrackingService {
  final updates = StreamController<LocationUpdate>.broadcast(sync: true);

  @override
  Stream<LocationUpdate> get locationStream => updates.stream;

  @override
  Future<bool> startTracking({List<RidePoint>? simulatedRoute}) async => true;

  @override
  void stopTracking() {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // No widgets are built here, which is the situation with the screen off.
  test('alerts fire from location updates alone, once each', () async {
    final notifications = _RecordingNotifications();
    final tracking = _FakeTracking();
    final container = ProviderContainer(
      overrides: [
        notificationServiceProvider.overrideWithValue(notifications),
        locationTrackingServiceProvider.overrideWithValue(tracking),
      ],
    );
    addTearDown(container.dispose);

    final repository = container.read(stationRepositoryProvider);
    container.read(selectedDirectionProvider.notifier).state =
        RouteDirection.northbound;
    container
        .read(selectedDestinationProvider.notifier)
        .state = await repository.getStationById('ortigas');
    await container
        .read(stationProgressionProvider.notifier)
        .initializeJourney();
    await container
        .read(locationTrackingNotifierProvider.notifier)
        .startTracking();

    final route = buildRoute([
      for (final r in container.read(stationProgressionProvider).stationRecords)
        r.station,
    ]);
    for (final point in route) {
      tracking.updates.add(
        LocationUpdate(
          latitude: point.lat,
          longitude: point.lng,
          rawSpeed: 10,
          smoothedSpeed: 10,
          accuracy: 5,
          timestamp: DateTime(2027),
        ),
      );
      await Future<void>.delayed(Duration.zero);
    }

    expect(notifications.sent, ['2 away', '1 away', 'arrived']);
  });
}
