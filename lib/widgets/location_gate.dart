import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/location_service.dart';

/// Makes sure location can be used before a trip. Without it the ride cannot
/// be followed, so a refusal blocks the trip and points to the settings.
Future<bool> ensureLocationAllowed(BuildContext context, WidgetRef ref) async {
  final notifier = ref.read(locationPermissionNotifierProvider.notifier);
  LocationPermissionStatus status() =>
      ref.read(locationPermissionNotifierProvider);

  await notifier.refreshStatus();
  if (!context.mounted) return false;
  if (status() == LocationPermissionStatus.deniedOnce ||
      status() == LocationPermissionStatus.unknown) {
    await notifier.requestPermissions();
    if (!context.mounted) return false;
  }
  if (status() == LocationPermissionStatus.granted) return true;

  final canOpenSettings =
      status() == LocationPermissionStatus.serviceDisabled ||
      status() == LocationPermissionStatus.deniedForever;
  await showDialog<void>(
    context: context,
    builder:
        (context) => AlertDialog(
          scrollable: true,
          title: Text(
            status() == LocationPermissionStatus.serviceDisabled
                ? 'Location is off'
                : 'Location is not allowed',
          ),
          content: const Text(
            'The app cannot follow your ride or alert you without it. '
            'Turn it on, then start the trip again.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(canOpenSettings ? 'Cancel' : 'OK'),
            ),
            if (canOpenSettings)
              FilledButton(
                onPressed: () {
                  Navigator.pop(context);
                  notifier.openSettings();
                },
                child: const Text('Open settings'),
              ),
          ],
        ),
  );
  return false;
}
