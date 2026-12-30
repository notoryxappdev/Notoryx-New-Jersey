import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';

class BlePermissionResult {
  const BlePermissionResult({required this.granted, required this.message});

  final bool granted;
  final String message;
}

/// Android 12+ needs BLUETOOTH_SCAN and BLUETOOTH_CONNECT.
/// Older Android versions need location for BLE scans.
Future<BlePermissionResult> ensureBlePermissions() async {
  if (!Platform.isAndroid) {
    return const BlePermissionResult(
      granted: false,
      message: 'This app is Android only.',
    );
  }

  final android = await DeviceInfoPlugin().androidInfo;
  final sdk = android.version.sdkInt;
  if (sdk >= 31) {
    final statuses = await [
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
    ].request();
    final scan = statuses[Permission.bluetoothScan];
    final connect = statuses[Permission.bluetoothConnect];
    final ok = (scan?.isGranted ?? false) && (connect?.isGranted ?? false);
    return BlePermissionResult(
      granted: ok,
      message: ok
          ? ''
          : 'Bluetooth Scan and Connect permissions are required on Android 12+.',
    );
  }

  final location = await Permission.locationWhenInUse.request();
  return BlePermissionResult(
    granted: location.isGranted,
    message: location.isGranted
        ? ''
        : 'Location permission is required for Bluetooth scanning on this Android version.',
  );
}

Future<bool> ensureLocationPermission() async {
  final status = await Permission.locationWhenInUse.request();
  return status.isGranted;
}
