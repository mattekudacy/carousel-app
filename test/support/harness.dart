import 'dart:async';

import 'package:carousel_app/data/station_repository.dart';
import 'package:carousel_app/main.dart';
import 'package:carousel_app/models/station.dart';
import 'package:carousel_app/services/location_service.dart';
import 'package:carousel_app/services/location_tracking_service.dart';
import 'package:carousel_app/services/notification_service.dart';
import 'package:carousel_app/services/simulated_ride.dart';
import 'package:carousel_app/services/station_provider.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Loaded once: a cached asset future does not complete in a later test's zone.
final repository = StationRepository();

/// The app's real fonts, so text takes the same room as on a phone.
Future<void> loadStationsAndFonts() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  await repository.loadStations();
  for (final (family, asset) in [
    ('Plus Jakarta Sans', 'assets/fonts/PlusJakartaSans.ttf'),
    ('Instrument Sans', 'assets/fonts/InstrumentSans.ttf'),
    ('MaterialIcons', 'fonts/MaterialIcons-Regular.otf'),
  ]) {
    await (FontLoader(family)..addFont(rootBundle.load(asset))).load();
  }
}

class FakeNotifications extends Fake implements NotificationService {
  bool allowed = true;
  final sent = <String>[];

  @override
  Future<bool> initialize() async => true;

  @override
  Future<bool> requestPermission() async => allowed;

  @override
  Future<bool> areNotificationsEnabled() async => allowed;

  @override
  Future<void> showStationAlert({
    required String stationName,
    required int stationsAway,
    String? eta,
  }) async => sent.add('$stationsAway away');

  @override
  Future<void> showArrivalNotification({required String stationName}) async =>
      sent.add('arrived');
}

class FakeLocation extends LocationService {
  LocationPermissionStatus status = LocationPermissionStatus.granted;
  LocationPermissionStatus afterRequest = LocationPermissionStatus.granted;
  int settingsOpened = 0;

  @override
  Future<LocationPermissionStatus> checkPermissionStatus() async => status;

  @override
  Future<LocationPermissionStatus> requestPermissions() async =>
      status = afterRequest;

  @override
  Future<bool> openLocationSettings() async {
    settingsOpened++;
    return true;
  }

  @override
  Future<bool> openAppSettings() async {
    settingsOpened++;
    return true;
  }
}

class FakeTracking extends LocationTrackingService {
  final updates = StreamController<LocationUpdate>.broadcast(sync: true);
  bool canStart = true;
  bool running = false;
  List<RidePoint>? simulatedRoute;

  @override
  Stream<LocationUpdate> get locationStream => updates.stream;

  @override
  Future<bool> startTracking({List<RidePoint>? simulatedRoute}) async {
    this.simulatedRoute = simulatedRoute;
    return running = canStart;
  }

  @override
  void stopTracking() => running = false;

  void moveTo(double lat, double lng, {double speed = 10}) {
    updates.add(
      LocationUpdate(
        latitude: lat,
        longitude: lng,
        rawSpeed: speed,
        smoothedSpeed: speed,
        accuracy: 5,
        timestamp: DateTime(2027),
      ),
    );
  }
}

class TestApp {
  final WidgetTester tester;
  final notifications = FakeNotifications();
  final location = FakeLocation();
  final tracking = FakeTracking();

  TestApp(this.tester);

  ProviderContainer get container =>
      ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));

  Future<void> pump({
    Size size = const Size(390, 844),
    double textScale = 1,
    bool dark = false,
    Map<String, Object> prefs = const {},
    Widget app = const CarouselApp(),
  }) async {
    SharedPreferences.setMockInitialValues({
      'app_theme_mode': dark ? 2 : 1,
      ...prefs,
    });
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          stationRepositoryProvider.overrideWithValue(repository),
          notificationServiceProvider.overrideWithValue(notifications),
          locationServiceProvider.overrideWithValue(location),
          locationTrackingServiceProvider.overrideWithValue(tracking),
        ],
        child: app,
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<Station> station(String id) async =>
      (await repository.getStationById(id))!;

  Future<void> select(RouteDirection direction, String stationId) async {
    final destination = await station(stationId);
    container.read(selectedDirectionProvider.notifier).state = direction;
    container.read(selectedDestinationProvider.notifier).state = destination;
    await tester.pumpAndSettle();
  }

  Future<void> startRide(RouteDirection direction, String stationId) async {
    await select(direction, stationId);
    await tester.tap(find.textContaining('Start ride to'));
    await tester.pumpAndSettle();
  }

  Future<void> moveToStation(String id, {double speed = 10}) async {
    final s = await station(id);
    tracking.moveTo(s.lat, s.lng, speed: speed);
    await tester.pumpAndSettle();
  }

  /// Far enough from [id] to have left it, heading for [next].
  Future<void> leaveStation(String id, String next, {double speed = 10}) async {
    final a = await station(id);
    final b = await station(next);
    final part = 150 / a.distanceTo(b);
    tracking.moveTo(
      a.lat + (b.lat - a.lat) * part,
      a.lng + (b.lng - a.lng) * part,
      speed: speed,
    );
    await tester.pumpAndSettle();
  }
}
