import 'package:carousel_app/models/station.dart';
import 'package:carousel_app/screens/active_ride_screen.dart';
import 'package:carousel_app/screens/set_alarm_screen.dart';
import 'package:carousel_app/services/location_service.dart';
import 'package:carousel_app/services/station_provider.dart';
import 'package:carousel_app/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/harness.dart';

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadStationsAndFonts);

  testWidgets('picks a direction and stop, then starts the ride', (
    tester,
  ) async {
    final app = TestApp(tester);
    await app.pump();
    expect(find.text('Choose a direction'), findsOneWidget);

    await tapVisible(tester, find.text('Northbound'));
    expect(find.text('Choose your stop'), findsOneWidget);

    await tapVisible(tester, find.text('Choose a stop'));
    expect(find.text('PITX'), findsNothing, reason: 'the line starts there');
    await tapVisible(tester, find.text('Ortigas'));

    expect(
      find.text(
        'First alert as you leave Buendia, 2\u00A0stops before Ortigas.',
        findRichText: true,
      ),
      findsOneWidget,
    );

    await tapVisible(tester, find.text('Start ride to Ortigas'));
    expect(find.byType(ActiveRideScreen), findsOneWidget);
    expect(app.tracking.running, isTrue);
    expect(app.tracking.simulatedRoute, isNull);
  });

  testWidgets('the threshold is shown, used and remembered', (tester) async {
    final app = TestApp(tester);
    await app.pump(prefs: {'alert_threshold': 4});
    await app.select(RouteDirection.southbound, 'ayala');
    expect(find.text('4 stops before'), findsOneWidget);
    expect(
      find.textContaining('leave Santolan, 4\u00A0stops', findRichText: true),
      findsOneWidget,
    );

    await tapVisible(tester, find.text('1'));
    expect(find.text('1 stop before'), findsOneWidget);
    expect(
      find.textContaining('leave Buendia, 1\u00A0stop', findRichText: true),
      findsOneWidget,
    );
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('alert_threshold'), 1);
  });

  testWidgets('turning around drops a stop the line starts at', (tester) async {
    final app = TestApp(tester);
    await app.pump();
    await app.select(RouteDirection.northbound, 'monumento');
    await tapVisible(tester, find.text('Southbound'));
    expect(app.container.read(selectedDestinationProvider), isNull);

    await app.select(RouteDirection.northbound, 'ayala');
    await tapVisible(tester, find.text('Southbound'));
    expect(app.container.read(selectedDestinationProvider)?.id, 'ayala');
  });

  testWidgets('a saved trip is added, selected and changed', (tester) async {
    final app = TestApp(tester);
    await app.pump();

    await tapVisible(tester, find.text('Add work'));
    expect(find.text('Choose a direction to see its stops.'), findsOneWidget);
    await tapVisible(tester, find.text('Southbound').last);
    await tapVisible(tester, find.text('Ayala'));
    expect(find.text('Work: Ayala'), findsOneWidget);
    expect(find.text('Start ride to Ayala'), findsOneWidget);

    await app.select(RouteDirection.northbound, 'ortigas');
    await tapVisible(tester, find.text('Work: Ayala'));
    expect(
      app.container.read(selectedDirectionProvider),
      RouteDirection.southbound,
    );
    expect(find.text('Start ride to Ayala'), findsOneWidget);

    await tapVisible(tester, find.byTooltip('Change work stop'));
    await tapVisible(tester, find.text('Ortigas'));
    expect(find.text('Work: Ortigas'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(
      prefs.getString('saved_trip_work'),
      '{"direction":"southbound","station":"ortigas"}',
    );
  });

  testWidgets('saved trips load, and broken ones count as empty', (
    tester,
  ) async {
    await TestApp(tester).pump(
      prefs: {
        'saved_trip_home': '{"direction":"northbound","station":"munoz"}',
        'saved_trip_work': '{"direction":"northbound","station":"gone"}',
      },
    );
    expect(find.text('Home: Muñoz/Roosevelt'), findsOneWidget);
    expect(find.text('Add work'), findsOneWidget);
  });

  testWidgets('location checks follow the phone and offer a fix', (
    tester,
  ) async {
    final app = TestApp(tester);
    app.location.status = LocationPermissionStatus.deniedOnce;
    await app.pump();
    expect(find.text('Notifications are allowed'), findsOneWidget);
    expect(find.text('Location is not allowed'), findsOneWidget);
    await tapVisible(tester, find.text('Allow'));
    expect(find.text('Location is on and allowed'), findsOneWidget);

    // Turned off in the phone's settings.
    app.location.status = LocationPermissionStatus.serviceDisabled;
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Turn on'));
    expect(app.location.settingsOpened, 1);

    await app.select(RouteDirection.northbound, 'ortigas');
    await tapVisible(tester, find.text('Start ride to Ortigas'));
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.byType(ActiveRideScreen), findsNothing);
  });

  testWidgets('refused notifications are shown and block the ride', (
    tester,
  ) async {
    final app = TestApp(tester);
    app.notifications.allowed = false;
    await app.pump();
    expect(find.text('Notifications are off'), findsOneWidget);
    await app.startRide(RouteDirection.northbound, 'ortigas');
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.byType(ActiveRideScreen), findsNothing);
  });

  testWidgets('the simulate button plays the route to the stop', (
    tester,
  ) async {
    final app = TestApp(tester);
    await app.pump(
      app: MaterialApp(
        theme: AppTheme.lightTheme,
        home: const SetAlarmScreen(showSimulateRide: true),
      ),
    );
    await app.select(RouteDirection.northbound, 'taft');
    await tapVisible(tester, find.text('Simulate ride (test)'));
    expect(find.text('Simulated ride · Northbound'), findsOneWidget);
    expect(app.tracking.simulatedRoute, isNotEmpty);
  });

  for (final dark in [false, true]) {
    for (final (direction, id) in [
      (RouteDirection.northbound, 'munoz'),
      (RouteDirection.southbound, 'roxas'),
    ]) {
      testWidgets('fits 360x640 at 200% text, $id, dark: $dark', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        final app = TestApp(tester);
        app.location.status = LocationPermissionStatus.deniedOnce;
        await app.pump(
          size: const Size(360, 640),
          textScale: 2,
          dark: dark,
          prefs: {
            'saved_trip_home': '{"direction":"northbound","station":"munoz"}',
            'alert_threshold': 5,
          },
        );
        await app.select(direction, id);
        final name = (await app.station(id)).name;

        // The primary button stays on screen without scrolling.
        final button = tester.getRect(find.byType(FilledButton));
        expect(button.bottom, lessThanOrEqualTo(640));
        expect(find.text('Start ride to $name'), findsOneWidget);

        for (final target in [
          'Direction',
          'Your stop',
          'How early to alert you',
          'Before you ride',
        ]) {
          await tester.ensureVisible(find.text(target));
          await tester.pumpAndSettle();
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
        }

        await tapVisible(tester, find.byTooltip('Change home stop'));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        handle.dispose();
      });
    }
  }
}
