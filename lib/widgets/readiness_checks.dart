import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/location_service.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';
import 'notification_gate.dart';

/// The things the app can really check before a ride, each with a fix.
class ReadinessChecks extends ConsumerStatefulWidget {
  const ReadinessChecks({super.key});

  @override
  ConsumerState<ReadinessChecks> createState() => _ReadinessChecksState();
}

class _ReadinessChecksState extends ConsumerState<ReadinessChecks> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Both can be changed in the phone's settings while the app is open.
    _lifecycle = AppLifecycleListener(
      onResume: () {
        ref.invalidate(notificationPermissionProvider);
        ref.read(locationPermissionNotifierProvider.notifier).refreshStatus();
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _fixNotifications() async {
    await ensureNotificationsAllowed(context, ref);
    if (mounted) ref.invalidate(notificationPermissionProvider);
  }

  @override
  Widget build(BuildContext context) {
    final notifications = ref.watch(notificationPermissionProvider);
    final location = ref.watch(locationPermissionNotifierProvider);
    final locationNotifier = ref.read(
      locationPermissionNotifierProvider.notifier,
    );

    return Card(
      child: Column(
        children: [
          if (notifications.isLoading && !notifications.hasValue)
            const _CheckRow(label: 'Checking notifications')
          else if (notifications.valueOrNull ?? false)
            const _CheckRow(label: 'Notifications are allowed', ok: true)
          else
            _CheckRow(
              label: 'Notifications are off',
              ok: false,
              fixLabel: 'Allow',
              onFix: _fixNotifications,
            ),
          const Divider(),
          switch (location) {
            LocationPermissionStatus.granted => const _CheckRow(
              label: 'Location is on and allowed',
              ok: true,
            ),
            LocationPermissionStatus.serviceDisabled => _CheckRow(
              label: 'Location is off',
              ok: false,
              fixLabel: 'Turn on',
              onFix: locationNotifier.openSettings,
            ),
            LocationPermissionStatus.deniedForever => _CheckRow(
              label: 'Location is blocked',
              ok: false,
              fixLabel: 'Settings',
              onFix: locationNotifier.openSettings,
            ),
            LocationPermissionStatus.deniedOnce => _CheckRow(
              label: 'Location is not allowed',
              ok: false,
              fixLabel: 'Allow',
              onFix: locationNotifier.requestPermissions,
            ),
            LocationPermissionStatus.unknown => _CheckRow(
              label: 'Location is not checked yet',
              fixLabel: 'Check',
              onFix: locationNotifier.requestPermissions,
            ),
          },
        ],
      ),
    );
  }
}

class _CheckRow extends StatelessWidget {
  final String label;

  /// Null while the answer is not known.
  final bool? ok;
  final String? fixLabel;
  final VoidCallback? onFix;

  const _CheckRow({required this.label, this.ok, this.fixLabel, this.onFix});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (icon, color) = switch (ok) {
      true => (Icons.check_circle, StatusColors.of(context).success),
      false => (Icons.error, scheme.error),
      null => (Icons.help_outline, scheme.onSurfaceVariant),
    };

    final fix =
        fixLabel == null
            ? null
            : TextButton(onPressed: onFix, child: Text(fixLabel!));
    // At large text sizes a button on the same line would break the label.
    final stacked = MediaQuery.textScalerOf(context).scale(16) > 22;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Row(
          children: [
            Icon(icon, color: color),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: Theme.of(context).textTheme.bodyLarge),
                  if (stacked && fix != null) fix,
                ],
              ),
            ),
            if (!stacked && fix != null) fix,
          ],
        ),
      ),
    );
  }
}
