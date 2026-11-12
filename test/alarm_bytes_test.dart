import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_zone_app/models/alarm.dart';

Alarm _alarm({
  int slot = 1,
  required int hour,
  int minute = 0,
  AlarmRepeat repeat = AlarmRepeat.once,
  AlarmSound sound = AlarmSound.sound1,
  bool enabled = true,
}) {
  return Alarm(
    slot: slot,
    time: TimeOfDay(hour: hour, minute: minute),
    isPM: hour >= 12,
    repeat: repeat,
    sound: sound,
    enabled: enabled,
  );
}

void main() {
  group('Alarm.fromBytes (aviso de la bocina, 0x004f)', () {
    test('aviso real: slot 2 configurado con los botones', () {
      // 21:36:12: slot 1 21:34 Once FM desactivada (ya sonó), slot 2 21:37 todos los días FM
      final now = DateTime(2026, 11, 10, 21, 36, 12);
      final r = Alarm.fromBytes([0x19, 0x15, 0x25, 0x15, 0x22, 0x30], now: now)!;

      expect(r.slot1.enabled, isFalse);
      expect(r.slot1.time, const TimeOfDay(hour: 21, minute: 34));
      expect(r.slot1.repeat, AlarmRepeat.once);
      expect(r.slot1.sound, AlarmSound.fm);
      expect(r.slot1.armedAt, isNull);

      expect(r.slot2.enabled, isTrue);
      expect(r.slot2.time, const TimeOfDay(hour: 21, minute: 37));
      expect(r.slot2.repeat, AlarmRepeat.everyDay);
      expect(r.slot2.sound, AlarmSound.fm);
      expect(r.slot2.armedAt, now);
    });

    test('es el inverso de toBytes', () {
      final cmd = Alarm.toBytes(
        slot1: _alarm(slot: 1, hour: 6, minute: 5, repeat: AlarmRepeat.mondayFriday, sound: AlarmSound.sound2),
        slot2: _alarm(slot: 2, hour: 0, minute: 0, repeat: AlarmRepeat.weekends, sound: AlarmSound.fm),
      );
      final r = Alarm.fromBytes(cmd)!;
      expect(Alarm.toBytes(slot1: r.slot1, slot2: r.slot2), cmd);
    });

    test('slots vacíos llegan con la hora de marcador y desactivados', () {
      final r = Alarm.fromBytes(Alarm.toBytes())!;
      expect(r.slot1.enabled, isFalse);
      expect(r.slot1.time, Alarm.placeholderTime(1));
      expect(r.slot2.time, Alarm.placeholderTime(2));
    });

    test('rechaza valores cortos u horas imposibles', () {
      expect(Alarm.fromBytes([0x19, 0x15, 0x25]), isNull);
      expect(Alarm.fromBytes([0x00, 0x18, 0x00, 0x00, 0x00, 0x00]), isNull); // hora 24
      expect(Alarm.fromBytes([0x00, 0x00, 0x3c, 0x00, 0x00, 0x00]), isNull); // minuto 60
    });
  });

  group('Alarm.toBytes', () {
    test('sin alarmas usa los marcadores de la app original (10:30 / 22:30)', () {
      expect(Alarm.toBytes(), [0x00, 22, 30, 10, 30, 0x00]);
    });

    test('las horas van en 24h, sin bit PM', () {
      int slot1HourByte(int hour) => Alarm.toBytes(slot1: _alarm(hour: hour))[3];

      expect(slot1HourByte(0), 0);
      expect(slot1HourByte(11), 11);
      expect(slot1HourByte(12), 12);
      expect(slot1HourByte(17), 0x11);
      expect(slot1HourByte(23), 23);
    });

    test('comando verificado en la bocina: Alarma 1 a las 17:39, Sound 1', () {
      // Este comando hizo sonar la bocina (captura HCI, 2026-11-10)
      final cmd = Alarm.toBytes(slot1: _alarm(slot: 1, hour: 17, minute: 39));
      expect(cmd, [0x80, 0x16, 0x1e, 0x11, 0x27, 0x00]);
    });

    test('comando verificado en la bocina: Mon–Fri 18:16 + fin de semana 18:18', () {
      // La 1 sonó un martes; la bocina mostró la 2 como fin de semana (2026-11-10)
      final cmd = Alarm.toBytes(
        slot1: _alarm(slot: 1, hour: 18, minute: 16, repeat: AlarmRepeat.mondayFriday),
        slot2: _alarm(slot: 2, hour: 18, minute: 18, repeat: AlarmRepeat.weekends),
      );
      expect(cmd, [0x88, 0x12, 0x12, 0x12, 0x10, 0x60]);
    });

    test('slot1 va en los bytes 3–4 y slot2 en los bytes 1–2', () {
      final cmd = Alarm.toBytes(
        slot1: _alarm(slot: 1, hour: 7, minute: 15),
        slot2: _alarm(slot: 2, hour: 18, minute: 45),
      );
      expect(cmd.sublist(1, 5), [18, 45, 7, 15]);
    });

    test('byte 0: habilitado y fuente de cada slot', () {
      final cmd = Alarm.toBytes(
        slot1: _alarm(slot: 1, hour: 7, sound: AlarmSound.fm, enabled: true),
        slot2: _alarm(slot: 2, hour: 8, sound: AlarmSound.sound2, enabled: true),
      );
      // 1 001 1 110 -> slot1 on, FM(1); slot2 on, Sound2(6)
      expect(cmd[0], 0x9E);

      final disabled = Alarm.toBytes(
        slot1: _alarm(slot: 1, hour: 7, sound: AlarmSound.sound2, enabled: false),
        slot2: _alarm(slot: 2, hour: 8, sound: AlarmSound.fm, enabled: false),
      );
      // 0 110 0 001 -> sin bits de habilitado, Sound2(6) y FM(1)
      expect(disabled[0], 0x61);
    });

    test('byte 5: repetición de cada slot; los bits de sleep van en 0', () {
      final cmd = Alarm.toBytes(
        slot1: _alarm(slot: 1, hour: 7, repeat: AlarmRepeat.everyDay),
        slot2: _alarm(slot: 2, hour: 8, repeat: AlarmRepeat.mondayFriday),
      );
      // 11 01 0000 -> everyDay(3), mondayFriday(1); el MT2000 no tiene sleep timer
      expect(cmd[5], 0xD0);
    });

    test('fuentes que no funcionan en el MT2000 vuelven a Sound 1 al leerlas', () {
      // Alarmas guardadas antes con USB(2), SD/Aux(3), AM(4), BT(5) o Calming(7)
      for (final v in [2, 3, 4, 5, 7]) {
        expect(AlarmSound.fromValue(v), AlarmSound.sound1);
      }
      expect(AlarmSound.fromValue(1), AlarmSound.fm);
      expect(AlarmSound.fromValue(6), AlarmSound.sound2);
    });
  });
}
