import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_zone_app/services/ble_uuids.dart';
import 'package:monster_zone_app/services/monster_zone_controller.dart';

void main() {
  group('isValidEqTone', () {
    test('acepta cada nibble de 1 a 13 (−6…+6)', () {
      expect(BleUuids.isValidEqTone(0x77), isTrue); // ambos en 0
      expect(BleUuids.isValidEqTone(0x11), isTrue); // ambos en −6
      expect(BleUuids.isValidEqTone(0xDD), isTrue); // ambos en +6
      expect(BleUuids.isValidEqTone(0x9D), isTrue); // valor visto en la bocina
    });

    test('rechaza nibbles fuera de rango', () {
      // 0x00 hace que la bocina emita un pitido agudo muy fuerte
      expect(BleUuids.isValidEqTone(0x00), isFalse);
      expect(BleUuids.isValidEqTone(0x70), isFalse);
      expect(BleUuids.isValidEqTone(0x07), isFalse);
      expect(BleUuids.isValidEqTone(0xE7), isFalse);
      expect(BleUuids.isValidEqTone(0x7E), isFalse);
      expect(BleUuids.isValidEqTone(0x100), isFalse);
    });
  });

  group('treble y bass', () {
    test('nibble alto = treble, nibble bajo = bass (verificado en la bocina)', () {
      // 97 -> pantalla "t 02"; 79 -> "b 02"; 57 -> "t- 02"
      expect(BleUuids.eqTreble(0x97), 2);
      expect(BleUuids.eqBass(0x97), 0);
      expect(BleUuids.eqBass(0x79), 2);
      expect(BleUuids.eqTreble(0x57), -2);
      expect(BleUuids.eqTreble(0x77), 0);
      expect(BleUuids.eqBass(0x77), 0);
    });

    test('eqToneFrom arma el byte y es inverso de eqTreble/eqBass', () {
      expect(BleUuids.eqToneFrom(treble: 0, bass: 0), 0x77);
      expect(BleUuids.eqToneFrom(treble: 6, bass: 0), 0xD7);
      expect(BleUuids.eqToneFrom(treble: 0, bass: -6), 0x71);
      for (int t = -6; t <= 6; t++) {
        for (int b = -6; b <= 6; b++) {
          final tone = BleUuids.eqToneFrom(treble: t, bass: b);
          expect(BleUuids.isValidEqTone(tone), isTrue);
          expect(BleUuids.eqTreble(tone), t);
          expect(BleUuids.eqBass(tone), b);
        }
      }
    });

    test('eqToneFrom recorta fuera de −6…+6 y nunca genera un tono inválido', () {
      expect(BleUuids.eqToneFrom(treble: 10, bass: -10), 0xD1);
      expect(BleUuids.eqToneFrom(treble: -7, bass: -7), 0x11);
    });
  });

  group('resolveEqTone (tono vigente al conectar)', () {
    test('caso real: la app escribió 77, la bocina sigue informando 1D -> vale 77', () {
      expect(
        MonsterZoneController.resolveEqTone(
          reported: 0x1D, savedWritten: 0x77, savedReported: 0x1D),
        0x77,
      );
    });

    test('alguien movió la perilla después -> vale lo que informa la bocina', () {
      expect(
        MonsterZoneController.resolveEqTone(
          reported: 0x16, savedWritten: 0x17, savedReported: 0x1D),
        0x16,
      );
    });

    test('sin datos guardados o con un tono guardado inválido -> lo informado', () {
      expect(MonsterZoneController.resolveEqTone(reported: 0x9D), 0x9D);
      expect(
        MonsterZoneController.resolveEqTone(
          reported: 0x1D, savedWritten: 0x00, savedReported: 0x1D),
        0x1D,
      );
    });
  });

  group('onEqReport (secuencia de conexión)', () {
    MonsterZoneController newController() =>
        MonsterZoneController(BluetoothDevice.fromId('AC:9A:22:9B:0C:6B'));

    test('la reemisión del valor leído al suscribirse no pisa el tono restaurado', () {
      final c = newController();
      c.onEqReport([5, 0, 0, 0, 0, 0, 0x1D]); // 1. lectura al conectar (valor viejo)
      c.eqTone = MonsterZoneController.resolveEqTone(
        reported: c.eqToneReported, savedWritten: 0x17, savedReported: 0x1D,
      ); // 2. restaurar lo que escribió la app
      c.onEqReport([5, 0, 0, 0, 0, 0, 0x1D]); // 3. reemisión al suscribirse
      expect(c.eqTone, 0x17);
    });

    test('un cambio real con la perilla sí actualiza el tono', () {
      final c = newController();
      c.onEqReport([5, 0, 0, 0, 0, 0, 0x1D]);
      c.eqTone = 0x17;
      c.onEqReport([5, 0, 0, 0, 0, 0, 0x16]);
      expect(c.eqTone, 0x16);
      expect(c.eqToneReported, 0x16);
    });

    test('ignora valores cortos o con tono inválido', () {
      final c = newController();
      c.onEqReport([5, 0, 0]);
      c.onEqReport([5, 0, 0, 0, 0, 0, 0x00]);
      expect(c.eqTone, BleUuids.eqToneNeutral);
    });
  });

  group('createEqCommand', () {
    test('por defecto envía el tono neutro 0x77, nunca 0x00', () {
      expect(BleUuids.createEqCommand(5), [0x05, 0, 0, 0, 0, 0, 0x77]);
    });

    test('conserva un tono válido', () {
      expect(BleUuids.createEqCommand(2, tone: 0x9D), [0x02, 0, 0, 0, 0, 0, 0x9D]);
    });

    test('reemplaza un tono inválido por el neutro', () {
      expect(BleUuids.createEqCommand(4, tone: 0x00), [0x04, 0, 0, 0, 0, 0, 0x77]);
    });
  });
}
