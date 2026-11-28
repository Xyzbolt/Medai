import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../models/location_reminder.dart';
import 'notification_service.dart';

/// Watches the device location and fires a notification once the user has
/// dwelled inside a [LocationReminder]'s radius for its dwell time.
///
/// On Android a foreground service keeps the watch prioritised while the app
/// process is alive. Fully surviving an OS kill would need a dedicated
/// background-service plugin.
class LocationReminderService {
  LocationReminderService._();

  static final LocationReminderService instance = LocationReminderService._();

  static const int _notificationIdBase = 2000;

  StreamSubscription<Position>? _sub;
  final Map<int, DateTime> _entered = <int, DateTime>{};
  final Set<int> _notified = <int>{};
  List<LocationReminder> _reminders = const <LocationReminder>[];
  bool _permissionBlocked = false;

  bool get isRunning => _sub != null;

  /// (Re)applies [reminders], starting or stopping the watch as needed.
  Future<void> apply(List<LocationReminder> reminders) async {
    _reminders = reminders.where((LocationReminder r) => r.enabled).toList();
    final Set<int> live = _reminders.map((LocationReminder r) => r.id).toSet();
    _entered.removeWhere((int k, _) => !live.contains(k));
    _notified.removeWhere((int k) => !live.contains(k));

    if (_reminders.isEmpty) {
      await stop();
      return;
    }
    if (_sub != null || _permissionBlocked) {
      return;
    }
    await _start();
  }

  Future<void> stop() async {
    await _sub?.cancel();
    _sub = null;
    _entered.clear();
    _notified.clear();
  }

  Future<void> _start() async {
    try {
      if (!await _ensurePermission()) {
        _permissionBlocked = true;
        return;
      }
      if (!await Geolocator.isLocationServiceEnabled()) {
        return;
      }

      final AndroidSettings android = AndroidSettings(
        accuracy: LocationAccuracy.medium,
        distanceFilter: 25,
        intervalDuration: Duration(seconds: 30),
        foregroundNotificationConfig: ForegroundNotificationConfig(
          notificationTitle: 'MedAI location reminders',
          notificationText: 'Watching your saved places',
          notificationChannelName: 'MedAI location reminders',
        ),
      );
      _sub = Geolocator.getPositionStream(locationSettings: android).listen(
        _onPosition,
        onError: (Object error) =>
            debugPrint('LocationReminderService stream error: $error'),
      );
    } catch (error) {
      debugPrint('LocationReminderService failed to start: $error');
    }
  }

  void _onPosition(Position position) {
    final DateTime now = DateTime.now();
    for (final LocationReminder reminder in _reminders) {
      final double distance = Geolocator.distanceBetween(
        position.latitude,
        position.longitude,
        reminder.lat,
        reminder.lng,
      );
      if (distance > reminder.radiusMeters) {
        _entered.remove(reminder.id);
        _notified.remove(reminder.id);
        continue;
      }
      final DateTime? enteredAt = _entered[reminder.id];
      if (enteredAt == null) {
        _entered[reminder.id] = now;
        continue;
      }
      final bool dwelled =
          now.difference(enteredAt).inMinutes >= reminder.dwellMinutes;
      if (dwelled && !_notified.contains(reminder.id)) {
        _notified.add(reminder.id);
        NotificationService.showNow(
          id: _notificationIdBase + reminder.id,
          title: 'You are near ${reminder.name}',
          body: reminder.dwellMinutes <= 0
              ? 'You just arrived at ${reminder.name}.'
              : 'You have been at ${reminder.name} for '
                    '${reminder.dwellMinutes} min.',
        );
      }
    }
  }

  /// Ensures at least while-in-use location access, requesting if needed.
  /// Clears the blocked flag when access is granted.
  Future<bool> ensurePermission() async {
    final bool granted = await _ensurePermission();
    if (granted) _permissionBlocked = false;
    return granted;
  }

  Future<bool> _ensurePermission() async {
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return permission == LocationPermission.always ||
        permission == LocationPermission.whileInUse;
  }
}
