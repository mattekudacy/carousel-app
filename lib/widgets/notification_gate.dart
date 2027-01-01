import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import '../services/notification_service.dart';

/// Asks for notification permission before a trip. Without it no alert can be
/// shown, so a refusal blocks the trip and points to the app's settings.
Future<bool> ensureNotificationsAllowed(
  BuildContext context,
  WidgetRef ref,
) async {
  final service = ref.read(notificationServiceProvider);
  await service.initialize();
  if (await service.requestPermission()) return true;
  if (!context.mounted) return false;

  await showDialog<void>(
    context: context,
    builder:
        (context) => AlertDialog(
          scrollable: true,
          title: const Text('Notifications are off'),
          content: const Text(
            'The app cannot alert you before your stop. '
            'Turn on notifications, then start the trip again.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(context);
                Geolocator.openAppSettings();
              },
              child: const Text('Open settings'),
            ),
          ],
        ),
  );
  return false;
}
