import 'package:carousel_app/models/station.dart';
import 'package:carousel_app/screens/active_ride_screen.dart';
import 'package:carousel_app/screens/set_alarm_screen.dart';
import 'package:carousel_app/services/edge_case_handler.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';

const north = RouteDirection.northbound;

void main() {
  setUpAll(loadStationsAndFonts);

  testWidgets('follows a ride from no GPS to arrival', (tester) async {
    final app = TestApp(tester);
    await app.pump();
    await app.startRide(north, 'ortigas');

    expect(find.text('Getting off at Ortigas'), findsOneWidget);
    expect(find.text('Finding your position'), findsOneWidget);
    expect(find.textContaining('Waiting for GPS'), findsOneWidget);
    expect(find.textContaining('left'), findsNothing);

    // Boarding between stations: a fix, but no made-up count from PITX.
    await app.leaveStation('taft', 'roxas');
    expect(find.text('Finding your position'), findsOneWidget);
    expect(find.textContaining('first station you reach'), findsOneWidget);
    expect(find.textContaining('min'), findsNothing);

    await app.moveToStation('taft');
    expect(find.text('5 stops left'), findsOneWidget);
    expect(find.textContaining('~'), findsOneWidget);
    expect(find.text('Here now'), findsOneWidget);
    expect(find.text('Tramo'), findsOneWidget);
    expect(find.text('+1 stop'), findsNWidgets(2));
    expect(find.text('Buendia'), findsOneWidget);
    expect(find.text('First alert'), findsOneWidget);

    await app.moveToStation('buendia');
    expect(find.text('2 stops left'), findsOneWidget);
    expect(app.notifications.sent, isEmpty);

    await app.leaveStation('buendia', 'guadalupe');
    expect(find.text('2 stops left'), findsOneWidget);
    expect(find.text('Just left'), findsOneWidget);
    expect(app.notifications.sent, ['2 away']);
    expect(find.text('Alert sent. Your stop is close.'), findsOneWidget);

    await app.moveToStation('guadalupe');
    expect(find.text('1 stop left'), findsOneWidget);

    await app.moveToStation('ortigas');
    expect(find.text('You have arrived'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.byType(ActiveRideScreen), findsNothing);
    expect(app.tracking.running, isFalse);
  });

  testWidgets('a stopped bus and old locations have no ETA', (tester) async {
    final app = TestApp(tester);
    await app.pump();
    await app.startRide(north, 'ortigas');
    await app.moveToStation('taft', speed: 0);
    expect(find.text('Bus stopped, no ETA'), findsOneWidget);
    expect(find.text('5 stops left'), findsOneWidget);

    for (var i = 0; i < 3; i++) {
      await app.moveToStation('taft');
    }
    expect(find.textContaining('~'), findsOneWidget);

    final handler = app.container.read(edgeCaseHandlerProvider.notifier);
    // ignore: invalid_use_of_protected_member
    handler.state = handler.state.copyWith(
      activeWarnings: [
        EdgeCaseWarning(
          type: EdgeCaseType.gpsLost,
          severity: WarningSeverity.critical,
          title: 'GPS Signal Lost',
          message: 'No location updates for 31s. Check GPS settings.',
          timestamp: DateTime(2027),
          isDismissible: false,
        ),
      ],
    );
    await tester.pumpAndSettle();
    expect(find.text('GPS Signal Lost'), findsOneWidget);
    expect(find.text('No recent location, no ETA'), findsOneWidget);
    expect(find.textContaining('~'), findsNothing);
  });

  testWidgets('stopping asks first, also with system back', (tester) async {
    final app = TestApp(tester);
    await app.pump();
    await app.startRide(north, 'ortigas');

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Stop this ride?'), findsOneWidget);
    await tester.tap(find.text('Keep riding'));
    await tester.pumpAndSettle();
    expect(find.byType(ActiveRideScreen), findsOneWidget);
    expect(app.tracking.running, isTrue);

    await tester.tap(find.text('Stop ride'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Stop ride'));
    await tester.pumpAndSettle();
    expect(find.byType(SetAlarmScreen), findsOneWidget);
    expect(app.tracking.running, isFalse);
  });

  testWidgets('says so when tracking cannot start', (tester) async {
    final app = TestApp(tester);
    app.tracking.canStart = false;
    await app.pump();
    await app.startRide(north, 'ortigas');
    expect(find.text('Not tracking'), findsOneWidget);

    app.tracking.canStart = true;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Finding your position'), findsOneWidget);
  });

  testWidgets('a second ride starts clean', (tester) async {
    final app = TestApp(tester);
    await app.pump();
    await app.startRide(north, 'ortigas');
    await app.moveToStation('ortigas');
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    await app.startRide(RouteDirection.southbound, 'ayala');
    expect(find.text('Finding your position'), findsOneWidget);
    await tester.tap(find.byTooltip('Ride details'));
    await tester.pumpAndSettle();
    expect(find.text('Not known yet'), findsNWidgets(4));
  });

  for (final dark in [false, true]) {
    testWidgets('fits 360x640 at 200% text, dark: $dark', (tester) async {
      final handle = tester.ensureSemantics();
      final app = TestApp(tester);
      await app.pump(size: const Size(360, 640), textScale: 2, dark: dark);

      Future<void> check() async {
        final scroll = tester.state<ScrollableState>(
          find.byType(Scrollable).first,
        );
        for (final end in [false, true]) {
          scroll.position.jumpTo(end ? scroll.position.maxScrollExtent : 0);
          await tester.pumpAndSettle();
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
        }
        // Pinned whatever the scroll position.
        final stop = tester.getRect(find.byType(OutlinedButton));
        expect(stop.bottom, lessThanOrEqualTo(640));
      }

      await app.startRide(north, 'munoz');
      await check();
      await app.moveToStation('roxas');
      // Slow enough, for long enough, to also show a warning.
      for (var i = 0; i < 12; i++) {
        await app.moveToStation('quezon_ave', speed: 0.52);
      }
      expect(find.text('Heavy Traffic'), findsOneWidget);
      await check();
      await app.leaveStation('smnorth', 'munoz');
      await check();
      handle.dispose();
    });
  }
}
