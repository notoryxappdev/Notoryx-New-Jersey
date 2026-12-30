import 'package:flutter_blue_plus/flutter_blue_plus.dart';

/// The Bluetooth scanning calls the client needs, kept separate so tests can
/// stand in for the phone's radio.
class BleScanner {
  const BleScanner();

  Future<bool> isBluetoothOn() async =>
      await FlutterBluePlus.adapterState.first == BluetoothAdapterState.on;

  Stream<List<ScanResult>> get results => FlutterBluePlus.scanResults;

  /// Emits the current value on listen, then every change.
  Stream<bool> get isScanning => FlutterBluePlus.isScanning;

  /// Returns once the scan has started, not when it ends.
  Future<void> start(Duration duration) => FlutterBluePlus.startScan(
    timeout: duration,
    androidUsesFineLocation: false,
  );

  Future<void> stop() => FlutterBluePlus.stopScan();
}
