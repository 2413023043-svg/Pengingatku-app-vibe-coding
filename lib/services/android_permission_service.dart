import 'dart:io';
import 'package:permission_handler/permission_handler.dart';

class AndroidPermissionReport {
  const AndroidPermissionReport({
    required this.notificationsGranted,
    required this.exactAlarmGranted,
    required this.batteryOptimizationIgnored,
  });

  final bool notificationsGranted;
  final bool exactAlarmGranted;
  final bool batteryOptimizationIgnored;

  bool get allCriticalGranted =>
      notificationsGranted && exactAlarmGranted;

  bool get isFullyOptimal =>
      notificationsGranted && exactAlarmGranted && batteryOptimizationIgnored;
}

class AndroidPermissionService {
  AndroidPermissionService._();
  static final AndroidPermissionService instance =
      AndroidPermissionService._();

  Future<AndroidPermissionReport> checkPermissions() async {
    if (!Platform.isAndroid) {
      return const AndroidPermissionReport(
        notificationsGranted: true,
        exactAlarmGranted: true,
        batteryOptimizationIgnored: true,
      );
    }

    final notifStatus = await Permission.notification.status;
    final exactAlarmStatus = await Permission.scheduleExactAlarm.status;
    final batteryStatus = await Permission.ignoreBatteryOptimizations.status;

    return AndroidPermissionReport(
      notificationsGranted: notifStatus.isGranted,
      exactAlarmGranted: exactAlarmStatus.isGranted,
      batteryOptimizationIgnored: batteryStatus.isGranted,
    );
  }

  Future<bool> requestNotifications() async {
    if (!Platform.isAndroid) return true;
    final status = await Permission.notification.request();
    return status.isGranted;
  }

  Future<bool> requestExactAlarm() async {
    if (!Platform.isAndroid) return true;
    final status = await Permission.scheduleExactAlarm.request();
    return status.isGranted;
  }

  Future<bool> requestIgnoreBatteryOptimizations() async {
    if (!Platform.isAndroid) return true;
    final status = await Permission.ignoreBatteryOptimizations.request();
    return status.isGranted;
  }

  Future<void> openSystemAppSettings() async {
    await openAppSettings();
  }
}
