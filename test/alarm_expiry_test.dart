import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_zone_app/models/alarm.dart';

Alarm _once(int hour, int minute, DateTime armedAt, {bool enabled = true}) => Alarm(
      slot: 1,
      time: TimeOfDay(hour: hour, minute: minute),
      isPM: hour >= 12,
      repeat: AlarmRepeat.once,
      sound: AlarmSound.fm,
      enabled: enabled,
      armedAt: armedAt,
    );

void main() {
  group('Alarm.hasFired (alarmas "Once")', () {
    // Caso real: guardada a las 20:49:55 para las 20:53
    final armed = DateTime(2026, 11, 10, 20, 49, 55);

    test('antes de su hora no ha sonado; desde su hora sí', () {
      final alarm = _once(20, 53, armed);
      expect(alarm.hasFired(DateTime(2026, 11, 10, 20, 52, 59)), isFalse);
      expect(alarm.hasFired(DateTime(2026, 11, 10, 20, 53, 0)), isTrue);
      expect(alarm.hasFired(DateTime(2026, 11, 11, 8, 0)), isTrue);
    });

    test('si la hora ya había pasado al activarla, suena al día siguiente', () {
      // Activada a las 20:49:55 para las 7:00 -> suena el 11 a las 7:00
      final alarm = _once(7, 0, armed);
      expect(alarm.hasFired(DateTime(2026, 11, 10, 23, 59)), isFalse);
      expect(alarm.hasFired(DateTime(2026, 11, 11, 7, 0)), isTrue);
    });

    test('activada en el mismo minuto de su hora -> al día siguiente', () {
      final alarm = _once(20, 49, armed);
      expect(alarm.hasFired(DateTime(2026, 11, 10, 20, 50)), isFalse);
      expect(alarm.hasFired(DateTime(2026, 11, 11, 20, 49)), isTrue);
    });

    test('medianoche: activada a las 23:57 para las 0:00', () {
      final alarm = _once(0, 0, DateTime(2026, 11, 10, 23, 57, 51));
      expect(alarm.hasFired(DateTime(2026, 11, 10, 23, 59, 59)), isFalse);
      expect(alarm.hasFired(DateTime(2026, 11, 11, 0, 0)), isTrue);
    });

    test('no aplica a alarmas repetidas, desactivadas o sin fecha de activación', () {
      final repeating = _once(20, 53, armed).copyWith(repeat: AlarmRepeat.everyDay);
      final later = DateTime(2026, 11, 12);
      expect(repeating.hasFired(later), isFalse);
      expect(_once(20, 53, armed, enabled: false).hasFired(later), isFalse);
      final legacy = Alarm(
        slot: 1,
        time: const TimeOfDay(hour: 20, minute: 53),
        isPM: true,
        repeat: AlarmRepeat.once,
        sound: AlarmSound.fm,
        enabled: true,
      );
      expect(legacy.hasFired(later), isFalse);
    });

    test('armedAt se conserva al guardar y leer', () {
      final alarm = _once(20, 53, armed);
      final restored = Alarm.fromJson(alarm.toJson());
      expect(restored.armedAt, armed);
    });
  });
}
