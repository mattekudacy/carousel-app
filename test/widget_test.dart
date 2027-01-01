import 'package:carousel_app/main.dart';
import 'package:carousel_app/services/location_service.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _GrantedLocationService extends LocationService {
  @override
  Future<LocationPermissionStatus> checkPermissionStatus() async =>
      LocationPermissionStatus.granted;
}

void main() {
  testWidgets('opens on direction selection once location is granted', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          locationServiceProvider.overrideWithValue(_GrantedLocationService()),
        ],
        child: const CarouselApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Select Your Direction'), findsOneWidget);
    expect(find.text('Northbound'), findsOneWidget);
    expect(find.text('Southbound'), findsOneWidget);
  });
}
