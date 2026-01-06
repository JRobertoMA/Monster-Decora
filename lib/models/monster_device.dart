import 'package:flutter_blue_plus/flutter_blue_plus.dart';

class MonsterDevice {
  final String id;
  final String name;
  final BluetoothDevice device;
  bool isConnected;
  int batteryLevel;
  int volume;
  bool isPowerOn; // Estado de power (true = encendido, false = standby)

  MonsterDevice({
    required this.id,
    required this.name,
    required this.device,
    this.isConnected = false,
    this.batteryLevel = 0,
    this.volume = 50,
    this.isPowerOn = false, // Por defecto en standby
  });

  factory MonsterDevice.fromScanResult(ScanResult result) {
    return MonsterDevice(
      id: result.device.remoteId.toString(),
      name: result.device.platformName.isNotEmpty
          ? result.device.platformName
          : 'Monster Zone',
      device: result.device,
    );
  }
}
