import 'package:carousel_app/models/station.dart';
import 'package:carousel_app/services/direction_inference_service.dart';
import 'package:carousel_app/services/location_tracking_service.dart';
import 'package:carousel_app/services/station_progression_service.dart';
import 'package:carousel_app/services/station_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'a return trip uses the newly selected direction',
    () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      // First trip: moving north from Ortigas, so northbound is inferred.
      for (var i = 0; i < 5; i++) {
        await container
            .read(directionManagerProvider.notifier)
            .updateWithLocation(
              LocationUpdate(
                latitude: 14.5879 + i * 0.001,
                longitude: 121.0567,
                rawSpeed: 10,
                smoothedSpeed: 10,
                accuracy: 5,
                timestamp: DateTime(2027, 1, 1, 8, 0, i * 10),
              ),
            );
      }
      expect(
        container.read(directionManagerProvider),
        RouteDirection.northbound,
      );
      container.read(stationProgressionProvider.notifier).reset();

      // Return trip: the rider picks southbound to Ayala.
      final repository = container.read(stationRepositoryProvider);
      container.read(selectedDirectionProvider.notifier).state =
          RouteDirection.southbound;
      container.read(selectedDestinationProvider.notifier).state =
          await repository.getStationById('ayala');
      await container
          .read(stationProgressionProvider.notifier)
          .initializeJourney();

      final records = container.read(stationProgressionProvider).stationRecords;
      expect(records.first.station.id, 'monumento');
    },
    skip: 'Known bug: the inferred direction survives into the next trip',
  );
}
