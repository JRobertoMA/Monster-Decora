import 'package:flutter_test/flutter_test.dart';
import 'package:monster_zone_app/services/ble_uuids.dart';

void main() {
  group('createFmTuneCommand', () {
    test('rango bajo (0x03) empieza en 87.5 con byte 0x6B', () {
      expect(BleUuids.createFmTuneCommand(87.5), [0x84, 0x03, 0x6B, 0x00]);
    });

    test('rango bajo termina en 102.3 con byte 0xFF', () {
      expect(BleUuids.createFmTuneCommand(102.3), [0x84, 0x03, 0xFF, 0x00]);
    });

    test('rango alto (0x04) empieza en 102.4 con byte 0x00', () {
      expect(BleUuids.createFmTuneCommand(102.4), [0x84, 0x04, 0x00, 0x00]);
    });

    test('rango alto termina en 108.0 con byte 0x38', () {
      expect(BleUuids.createFmTuneCommand(108.0), [0x84, 0x04, 0x38, 0x00]);
    });

    test('frecuencias fuera de 87.5–108.0 lanzan ArgumentError', () {
      expect(() => BleUuids.createFmTuneCommand(87.4), throwsArgumentError);
      expect(() => BleUuids.createFmTuneCommand(108.1), throwsArgumentError);
    });
  });

  group('parseFmNotification', () {
    test('ida y vuelta en todo el rango, en pasos de 0.1 MHz', () {
      for (int tenths = 875; tenths <= 1080; tenths++) {
        final freq = tenths / 10.0;
        final cmd = BleUuids.createFmTuneCommand(freq);
        // La bocina notifica con 0x0A como último byte
        final notification = [cmd[0], cmd[1], cmd[2], 0x0A];
        final parsed = BleUuids.parseFmNotification(notification);
        expect(parsed, isNotNull, reason: 'freq $freq');
        expect(parsed!, closeTo(freq, 0.001), reason: 'freq $freq');
      }
    });

    test('notificaciones inválidas devuelven null', () {
      expect(BleUuids.parseFmNotification([0x84, 0x03]), isNull);
      expect(BleUuids.parseFmNotification([0x81, 0x03, 0x6B, 0x0A]), isNull);
      expect(BleUuids.parseFmNotification([0x84, 0x05, 0x6B, 0x0A]), isNull);
      expect(BleUuids.parseFmNotification([0x84, 0x03, 0x6A, 0x0A]), isNull);
      expect(BleUuids.parseFmNotification([0x84, 0x04, 0x39, 0x0A]), isNull);
    });
  });
}
