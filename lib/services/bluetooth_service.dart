import 'dart:async';
import 'dart:developer' as developer;
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import '../models/monster_device.dart';
import 'ble_uuids.dart';

class BluetoothService {
  static final BluetoothService _instance = BluetoothService._internal();
  factory BluetoothService() => _instance;
  BluetoothService._internal();

  final StreamController<List<MonsterDevice>> _devicesController =
      StreamController<List<MonsterDevice>>.broadcast();
  final List<MonsterDevice> _discoveredDevices = [];

  Stream<List<MonsterDevice>> get devicesStream => _devicesController.stream;
  List<MonsterDevice> get devices => _discoveredDevices;

  bool _isScanning = false;
  bool get isScanning => _isScanning;

  /// Verifica si un dispositivo es Monster Zone basado en sus servicios
  bool _isMonsterZoneDevice(ScanResult result) {
    // Verificar por nombre
    final name = result.device.platformName.toLowerCase();
    if (name.contains('monster') ||
        name.contains('acoustmax') ||
        name.contains('ac:9a:22')) {
      return true;
    }

    // Verificar por UUIDs de servicio
    final serviceUuids = result.advertisementData.serviceUuids
        .map((uuid) => uuid.toString().toLowerCase())
        .toList();

    for (final monsterService in BleUuids.allMonsterServices) {
      if (serviceUuids.contains(monsterService.toLowerCase())) {
        return true;
      }
    }

    // Verificar por MAC address conocida (AC:9A:22:9B:0C:6B)
    if (result.device.remoteId.toString().toUpperCase().startsWith('AC:9A:22')) {
      return true;
    }

    return false;
  }

  Future<void> startScan() async {
    if (_isScanning) return;

    _discoveredDevices.clear();
    _isScanning = true;

    try {
      // Start scanning for devices
      await FlutterBluePlus.startScan(
        timeout: const Duration(seconds: 15),
      );

      // Listen to scan results
      FlutterBluePlus.scanResults.listen((results) {
        for (ScanResult result in results) {
          // Filter for Monster Zone devices
          if (_isMonsterZoneDevice(result)) {
            final existingIndex = _discoveredDevices.indexWhere(
              (d) => d.id == result.device.remoteId.toString(),
            );

            if (existingIndex == -1) {
              _discoveredDevices.add(MonsterDevice.fromScanResult(result));
              _devicesController.add(_discoveredDevices);

              developer.log(
                'Found Monster Zone device: ${result.device.platformName} (${result.device.remoteId})',
                name: 'BluetoothService',
              );
            }
          }
        }
      });
    } catch (e) {
      developer.log('Error scanning: $e', name: 'BluetoothService');
    }
  }

  Future<void> stopScan() async {
    await FlutterBluePlus.stopScan();
    _isScanning = false;
  }

  Future<bool> connectToDevice(MonsterDevice device) async {
    try {
      developer.log(
        'Connecting to ${device.name}...',
        name: 'BluetoothService',
      );

      await device.device.connect(
        timeout: const Duration(seconds: 15),
      );

      device.isConnected = true;
      _devicesController.add(_discoveredDevices);

      developer.log('Connected successfully!', name: 'BluetoothService');

      // Discover services
      final services = await device.device.discoverServices();

      developer.log(
        'Discovered ${services.length} services',
        name: 'BluetoothService',
      );

      // Log all services and characteristics for debugging
      for (var service in services) {
        developer.log(
          'Service: ${service.uuid}',
          name: 'BluetoothService',
        );

        for (var characteristic in service.characteristics) {
          developer.log(
            '  Characteristic: ${characteristic.uuid} - Properties: ${characteristic.properties}',
            name: 'BluetoothService',
          );
        }
      }

      return true;
    } catch (e) {
      developer.log('Error connecting: $e', name: 'BluetoothService');
      return false;
    }
  }

  Future<void> disconnectDevice(MonsterDevice device) async {
    try {
      await device.device.disconnect();
      device.isConnected = false;
      _devicesController.add(_discoveredDevices);
      developer.log('Disconnected from device', name: 'BluetoothService');
    } catch (e) {
      developer.log('Error disconnecting: $e', name: 'BluetoothService');
    }
  }

  /// Lee información del dispositivo
  Future<Map<String, String>> readDeviceInformation(
      BluetoothDevice device) async {
    final info = <String, String>{};

    try {
      final services = await device.discoverServices();
      final deviceInfoService = services.firstWhere(
        (s) => s.uuid.toString() == BleUuids.deviceInformation,
        orElse: () => throw Exception('Device Information service not found'),
      );

      // Leer información del fabricante
      try {
        final manufacturerChar = deviceInfoService.characteristics.firstWhere(
          (c) => c.uuid.toString() == BleUuids.manufacturerNameChar,
        );
        final value = await manufacturerChar.read();
        info['manufacturer'] = String.fromCharCodes(value);
      } catch (e) {
        developer.log('Could not read manufacturer', name: 'BluetoothService');
      }

      // Leer modelo
      try {
        final modelChar = deviceInfoService.characteristics.firstWhere(
          (c) => c.uuid.toString() == BleUuids.modelNumberChar,
        );
        final value = await modelChar.read();
        info['model'] = String.fromCharCodes(value);
      } catch (e) {
        developer.log('Could not read model', name: 'BluetoothService');
      }

      // Leer firmware
      try {
        final firmwareChar = deviceInfoService.characteristics.firstWhere(
          (c) => c.uuid.toString() == BleUuids.firmwareRevisionChar,
        );
        final value = await firmwareChar.read();
        info['firmware'] = String.fromCharCodes(value);
      } catch (e) {
        developer.log('Could not read firmware', name: 'BluetoothService');
      }
    } catch (e) {
      developer.log(
        'Error reading device information: $e',
        name: 'BluetoothService',
      );
    }

    return info;
  }

  /// Escribe un valor a una característica específica
  Future<bool> writeCharacteristic(
    BluetoothDevice device,
    String serviceUuid,
    String characteristicUuid,
    List<int> value,
  ) async {
    try {
      final services = await device.discoverServices();
      final service = services.firstWhere(
        (s) => s.uuid.toString().toLowerCase() == serviceUuid.toLowerCase(),
        orElse: () => throw Exception('Service $serviceUuid not found'),
      );

      final characteristic = service.characteristics.firstWhere(
        (c) =>
            c.uuid.toString().toLowerCase() == characteristicUuid.toLowerCase(),
        orElse: () =>
            throw Exception('Characteristic $characteristicUuid not found'),
      );

      await characteristic.write(value);
      developer.log(
        'Wrote value to $characteristicUuid: $value',
        name: 'BluetoothService',
      );
      return true;
    } catch (e) {
      developer.log(
        'Error writing characteristic: $e',
        name: 'BluetoothService',
      );
      return false;
    }
  }

  /// Lee un valor de una característica específica
  Future<List<int>?> readCharacteristic(
    BluetoothDevice device,
    String serviceUuid,
    String characteristicUuid,
  ) async {
    try {
      final services = await device.discoverServices();
      final service = services.firstWhere(
        (s) => s.uuid.toString().toLowerCase() == serviceUuid.toLowerCase(),
        orElse: () => throw Exception('Service $serviceUuid not found'),
      );

      final characteristic = service.characteristics.firstWhere(
        (c) =>
            c.uuid.toString().toLowerCase() == characteristicUuid.toLowerCase(),
        orElse: () =>
            throw Exception('Characteristic $characteristicUuid not found'),
      );

      final value = await characteristic.read();
      developer.log(
        'Read value from $characteristicUuid: $value',
        name: 'BluetoothService',
      );
      return value;
    } catch (e) {
      developer.log(
        'Error reading characteristic: $e',
        name: 'BluetoothService',
      );
      return null;
    }
  }

  Future<bool> checkBluetoothState() async {
    final state = await FlutterBluePlus.adapterState.first;
    return state == BluetoothAdapterState.on;
  }

  void dispose() {
    _devicesController.close();
  }
}
