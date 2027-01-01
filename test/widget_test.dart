import 'package:carousel_app/screens/set_alarm_screen.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';

void main() {
  setUpAll(loadStationsAndFonts);

  testWidgets('opens on the set alarm screen', (tester) async {
    await TestApp(tester).pump();

    expect(find.byType(SetAlarmScreen), findsOneWidget);
    expect(find.text('Northbound'), findsOneWidget);
    expect(find.text('Southbound'), findsOneWidget);
  });
}
