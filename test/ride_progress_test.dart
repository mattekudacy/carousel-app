import 'package:carousel_app/models/station.dart';
import 'package:carousel_app/services/location_tracking_service.dart';
import 'package:carousel_app/services/notification_service.dart';
import 'package:carousel_app/services/ride_progress.dart';
import 'package:carousel_app/services/simulated_ride.dart';
import 'package:carousel_app/services/station_progression_service.dart';
import 'package:carousel_app/services/station_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/harness.dart';

void main() {
  setUpAll(loadStationsAndFonts);

  // The stop named on screen must be the one that really sets off the alert.
  for (final (direction, id, threshold, expected) in [
    (RouteDirection.northbound, 'ortigas', 2, 'buendia'),
    (RouteDirection.southbound, 'ayala', 1, 'buendia'),
    (RouteDirection.southbound, 'taft', 5, 'ortigas'),
    (RouteDirection.northbound, 'roxas', 2, 'pitx'),
    (RouteDirection.northbound, 'moa', 2, null),
  ]) {
    test('${direction.name} to $id, $threshold before: '
        'first alert after ${expected ?? 'the first fix'}', () async {
      SharedPreferences.setMockInitialValues({});
      final notifications = FakeNotifications();
      final tracking = FakeTracking();
      final container = ProviderContainer(
        overrides: [
          stationRepositoryProvider.overrideWithValue(repository),
          notificationServiceProvider.overrideWithValue(notifications),
          locationTrackingServiceProvider.overrideWithValue(tracking),
        ],
      );
      addTearDown(container.dispose);

      container.read(selectedDirectionProvider.notifier).state = direction;
      container
          .read(selectedDestinationProvider.notifier)
          .state = await repository.getStationById(id);
      await container.read(alertThresholdProvider.notifier).set(threshold);
      await container
          .read(stationProgressionProvider.notifier)
          .initializeJourney();
      await container
          .read(locationTrackingNotifierProvider.notifier)
          .startTracking();

      final stops = container.read(rideProgressProvider).stops;
      final predicted = container.read(rideAlertStopProvider);
      expect(predicted == null ? null : stops[predicted].id, expected);

      RideProgress? atFirstAlert;
      var fixes = 0;
      for (final point in buildRoute(stops)) {
        tracking.moveTo(point.lat, point.lng);
        fixes++;
        await Future<void>.delayed(Duration.zero);
        if (notifications.sent.isNotEmpty) {
          atFirstAlert = container.read(rideProgressProvider);
          break;
        }
      }

      if (expected == null) {
        expect(fixes, 1);
      } else {
        expect(atFirstAlert!.position, predicted);
        expect(atFirstAlert.isAtStop, isFalse);
        expect(atFirstAlert.stopsLeft, threshold);
        expect(notifications.sent, ['$threshold away']);
      }
    });
  }

  test('no position until a station has been reached', () async {
    final service = StationProgressionService(repository);
    var state = await service.initializeJourney(
      direction: RouteDirection.northbound,
      destination: (await repository.getStationById('ortigas'))!,
    );
    // Between Guadalupe and Ortigas, close to neither.
    state = service.updateProgression(
      currentState: state,
      latitude: 14.5775,
      longitude: 121.0512,
      direction: RouteDirection.northbound,
    );
    expect(RideProgress.of(state).stopsLeft, isNull);
  });
}
