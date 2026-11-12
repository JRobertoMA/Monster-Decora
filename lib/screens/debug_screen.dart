import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/bluetooth_provider.dart';
import '../services/ble_uuids.dart';

/// Pantalla de diagnóstico (solo builds de debug) para explorar el protocolo.
///
/// Las respuestas de la bocina se ven en la captura HCI y en
/// `adb logcat -s flutter`, no en esta pantalla.
class DebugScreen extends StatefulWidget {
  const DebugScreen({super.key});

  /// Handles de escritura confirmados por captura HCI (2026-11-10).
  /// El servicio OTA (0xfee8) se excluye a propósito: escribir ahí puede
  /// dañar el firmware.
  static const Map<String, String> writeHandles = {
    '0x0024 D0 Sistema': BleUuids.d0SystemWriteChar,
    '0x002c D1 Volumen': BleUuids.d1VolumeWriteChar,
    '0x0034 D2 EQ': BleUuids.d2EqWriteChar,
    '0x003c D3 Luces': BleUuids.d3LightWriteChar,
    '0x0044 D5 Reloj': BleUuids.d5ClockWriteChar,
    '0x004c D6 Alarmas': BleUuids.d6AlarmWriteChar,
    '0x0054 D8 Pass-through': BleUuids.d8PassThroughWriteChar,
  };

  @override
  State<DebugScreen> createState() => _DebugScreenState();
}

class _DebugScreenState extends State<DebugScreen> {
  final _systemParams = TextEditingController(text: '00 00');
  final _rawHex = TextEditingController();
  String _handle = DebugScreen.writeHandles.keys.first;
  final List<String> _history = [];

  @override
  void dispose() {
    _systemParams.dispose();
    _rawHex.dispose();
    super.dispose();
  }

  /// "84 03 6b" / "84036B" / "84-03-6b" -> [0x84, 0x03, 0x6b]
  static List<int>? _parseHex(String text) {
    final clean = text.replaceAll(RegExp(r'[\s\-:,]'), '');
    if (clean.isEmpty || clean.length.isOdd) return null;
    final bytes = <int>[];
    for (int i = 0; i < clean.length; i += 2) {
      final b = int.tryParse(clean.substring(i, i + 2), radix: 16);
      if (b == null) return null;
      bytes.add(b);
    }
    return bytes;
  }

  static String _hex(List<int> bytes) =>
      bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ');

  Future<void> _send(String label, String uuid, List<int> bytes) async {
    final controller =
        Provider.of<BluetoothProvider>(context, listen: false).controller;
    if (controller == null) {
      _log('Sin conexión');
      return;
    }
    final ok = await controller.writeToCharacteristic(uuid, bytes);
    _log('${ok ? 'OK ' : 'ERROR '}$label <- ${_hex(bytes)}');
  }

  void _log(String line) {
    final now = TimeOfDay.now();
    final stamp =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    if (!mounted) return;
    setState(() => _history.insert(0, '$stamp  $line'));
  }

  void _sendSystem(int command) {
    final params = _parseHex(_systemParams.text);
    if (params == null || params.length != 2) {
      _log('Parámetros inválidos: escribe 2 bytes, p. ej. "00 00"');
      return;
    }
    _send('0x0024 D0 Sistema', BleUuids.d0SystemWriteChar, [command, ...params]);
  }

  void _sendRaw() {
    final bytes = _parseHex(_rawHex.text);
    if (bytes == null) {
      _log('Hex inválido');
      return;
    }
    // Un tono de EQ fuera de rango provoca un pitido agudo muy fuerte
    if (DebugScreen.writeHandles[_handle] == BleUuids.d2EqWriteChar &&
        bytes.length >= 7 &&
        !BleUuids.isValidEqTone(bytes[6])) {
      _log('Bloqueado: byte 6 del EQ fuera de rango (cada nibble 1–D)');
      return;
    }
    _send(_handle, DebugScreen.writeHandles[_handle]!, bytes);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Diagnóstico BLE')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Comandos de sistema por determinar (D0)'),
          const SizedBox(height: 8),
          TextField(
            controller: _systemParams,
            decoration: const InputDecoration(
              labelText: 'Parámetros (2 bytes hex)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: () => _sendSystem(0x83),
                  child: const Text('Enviar 0x83'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => _sendSystem(0x85),
                  child: const Text('Enviar 0x85'),
                ),
              ),
            ],
          ),
          const Divider(height: 32),
          const Text('Escritura cruda'),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: _handle,
            items: DebugScreen.writeHandles.keys
                .map((k) => DropdownMenuItem(value: k, child: Text(k)))
                .toList(),
            onChanged: (v) => setState(() => _handle = v ?? _handle),
            decoration: const InputDecoration(border: OutlineInputBorder()),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _rawHex,
            decoration: const InputDecoration(
              labelText: 'Bytes hex, p. ej. 84 03 6b',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          ElevatedButton(onPressed: _sendRaw, child: const Text('Enviar')),
          const Divider(height: 32),
          const Text('Historial'),
          ..._history.map((line) => Text(line, style: const TextStyle(fontFamily: 'monospace'))),
        ],
      ),
    );
  }
}
