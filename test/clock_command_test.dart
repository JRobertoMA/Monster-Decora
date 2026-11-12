import 'package:flutter_test/flutter_test.dart';
import 'package:monster_zone_app/services/ble_uuids.dart';

void main() {
  group('createClockCommand', () {
    test('comando real de la captura: martes 10-nov-2026 17:08:21, 12 h', () {
      final cmd = BleUuids.createClockCommand(DateTime(2026, 11, 10, 17, 8, 21));
      expect(cmd, [0x1a, 0x2b, 0x0a, 0x11, 0x08, 0x15]);
    });

    test('bit 7 de la hora = pantalla en 24 h (verificado: 94 -> "20:45")', () {
      final time = DateTime(2026, 11, 10, 20, 45, 0);
      expect(BleUuids.createClockCommand(time), [0x1a, 0x2b, 0x0a, 0x14, 0x2d, 0x00]);
      expect(
        BleUuids.createClockCommand(time, use24h: true),
        [0x1a, 0x2b, 0x0a, 0x94, 0x2d, 0x00],
      );
    });

    test('medianoche y mediodía en ambos formatos', () {
      expect(BleUuids.createClockCommand(DateTime(2026, 11, 10, 0, 0))[3], 0x00);
      expect(BleUuids.createClockCommand(DateTime(2026, 11, 10, 12, 0))[3], 0x0c);
      expect(BleUuids.createClockCommand(DateTime(2026, 11, 10, 0, 0), use24h: true)[3], 0x80);
      expect(BleUuids.createClockCommand(DateTime(2026, 11, 10, 23, 0), use24h: true)[3], 0x97);
    });

    test('día de la semana ISO en el nibble alto del byte 1 (domingo = 7)', () {
      // 15-nov-2026 es domingo
      expect(BleUuids.createClockCommand(DateTime(2026, 11, 15))[1], 0x7b);
    });
  });
}
