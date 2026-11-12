import 'dart:developer' as developer;
import 'package:flutter/material.dart';

/// Modelo de alarma para Monster Zone speaker
class Alarm {
  final int slot; // 1 o 2
  final TimeOfDay time; // Hora y minutos
  final bool isPM; // AM/PM
  final AlarmRepeat repeat; // Patrón de repetición
  final AlarmSound sound; // Fuente de audio
  final bool enabled; // Activa/Desactivada

  /// Cuándo se guardó o activó por última vez. Sirve para saber si una alarma
  /// "Once" ya sonó: la bocina la desactiva sola pero no lo avisa.
  final DateTime? armedAt;

  Alarm({
    required this.slot,
    required this.time,
    required this.isPM,
    required this.repeat,
    required this.sound,
    this.enabled = false,
    this.armedAt,
  });

  /// Convierte AMBAS alarmas a bytes según el protocolo BLE
  /// El protocolo requiere enviar siempre ambos slots en cada comando de 6 bytes
  static List<int> toBytes({Alarm? slot1, Alarm? slot2}) {
    List<int> cmd = [0, 0, 0, 0, 0, 0];

    // Crear alarmas vacías si no existen
    // La app original usa 22:30 (10:30 PM) como placeholder para slots vacíos
    slot1 ??= Alarm(
      slot: 1,
      time: placeholderTime(1),
      isPM: false,
      repeat: AlarmRepeat.once,
      sound: AlarmSound.sound1,
      enabled: false,
    );

    slot2 ??= Alarm(
      slot: 2,
      time: placeholderTime(2), // 22:30, como la app original
      isPM: false,
      repeat: AlarmRepeat.once,
      sound: AlarmSound.sound1,
      enabled: false,
    );

    // IMPORTANTE: las horas van en formato 24h (0-23), igual que el reloj (D5).
    // Con 12h + bit PM en bit 7 la bocina acepta la escritura pero la alarma
    // nunca suena (verificado en la bocina con captura HCI, 2026-11-10).

    // Byte 0: Estado y Fuentes de Audio de ambos slots
    // Bit 7: Slot 1 enabled
    // Bits 6-4: Slot 1 source
    // Bit 3: Slot 2 enabled
    // Bits 2-0: Slot 2 source
    int byte0 = 0;

    // Slot 1
    if (slot1.enabled) byte0 |= 0x80;              // Bit 7
    byte0 |= (slot1.sound.value & 0x07) << 4;      // Bits 6-4

    // Slot 2
    if (slot2.enabled) byte0 |= 0x08;              // Bit 3
    byte0 |= (slot2.sound.value & 0x07);           // Bits 2-0

    cmd[0] = byte0;

    // Byte 1: Hora de Slot 2 (24h)
    cmd[1] = slot2.time.hour;

    // Byte 2: Minutos de Slot 2
    cmd[2] = slot2.time.minute;

    // Byte 3: Hora de Slot 1 (24h)
    cmd[3] = slot1.time.hour;

    // Byte 4: Minutos de Slot 1
    cmd[4] = slot1.time.minute;

    // Byte 5: Patrones de Repetición
    // Bits 7-6: Repeat Slot 1
    // Bits 5-4: Repeat Slot 2
    // Bits 3-0: sleep timer en otros modelos; el MT2000 no lo tiene (manual)
    int byte5 = 0;
    byte5 |= ((slot1.repeat.value & 0x03) << 6); // Bits 7-6 para Slot 1
    byte5 |= ((slot2.repeat.value & 0x03) << 4); // Bits 5-4 para Slot 2

    cmd[5] = byte5;

    developer.log(
      'Alarm command: ${cmd.map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ')} '
      '(slot1 ${slot1.time.hour}:${slot1.time.minute} enabled=${slot1.enabled}, '
      'slot2 ${slot2.time.hour}:${slot2.time.minute} enabled=${slot2.enabled})',
      name: 'Alarm',
    );

    return cmd;
  }

  /// Inverso de [toBytes]: interpreta el aviso de alarmas de la bocina
  /// (característica 0x004f). Usa el mismo formato de 6 bytes que la escritura;
  /// la bocina lo envía al configurar alarmas con sus botones.
  /// Verificado: `19 15 25 15 22 30` = slot 1 21:34 Once FM desactivada,
  /// slot 2 21:37 todos los días FM activa (2026-11-10).
  ///
  /// [now] se usa como [armedAt] de las alarmas activas (ver [hasFired]).
  /// Devuelve null si el valor no tiene el formato esperado.
  static ({Alarm slot1, Alarm slot2})? fromBytes(List<int> bytes, {DateTime? now}) {
    if (bytes.length < 6) return null;
    final h2 = bytes[1], m2 = bytes[2], h1 = bytes[3], m1 = bytes[4];
    if (h1 > 23 || h2 > 23 || m1 > 59 || m2 > 59) return null;
    final armedAt = now ?? DateTime.now();

    Alarm slot(int number, {required bool enabled, required int sound,
        required int hour, required int minute, required int repeat}) {
      return Alarm(
        slot: number,
        time: TimeOfDay(hour: hour, minute: minute),
        isPM: hour >= 12,
        repeat: AlarmRepeat.fromValue(repeat),
        sound: AlarmSound.fromValue(sound),
        enabled: enabled,
        armedAt: enabled ? armedAt : null,
      );
    }

    return (
      slot1: slot(1,
          enabled: bytes[0] & 0x80 != 0,
          sound: (bytes[0] >> 4) & 0x07,
          hour: h1,
          minute: m1,
          repeat: (bytes[5] >> 6) & 0x03),
      slot2: slot(2,
          enabled: bytes[0] & 0x08 != 0,
          sound: bytes[0] & 0x07,
          hour: h2,
          minute: m2,
          repeat: (bytes[5] >> 4) & 0x03),
    );
  }

  /// Hora del marcador que la app envía para un slot vacío (ver [toBytes])
  static TimeOfDay placeholderTime(int slot) =>
      slot == 1 ? const TimeOfDay(hour: 10, minute: 30) : const TimeOfDay(hour: 22, minute: 30);

  /// Crea una copia de la alarma con campos modificados
  Alarm copyWith({
    int? slot,
    TimeOfDay? time,
    bool? isPM,
    AlarmRepeat? repeat,
    AlarmSound? sound,
    bool? enabled,
    DateTime? armedAt,
  }) {
    return Alarm(
      slot: slot ?? this.slot,
      time: time ?? this.time,
      isPM: isPM ?? this.isPM,
      repeat: repeat ?? this.repeat,
      sound: sound ?? this.sound,
      enabled: enabled ?? this.enabled,
      armedAt: armedAt ?? this.armedAt,
    );
  }

  /// true si es una alarma "Once" activa cuya hora ya pasó desde que se activó.
  /// La bocina la desactiva sola después de sonar, sin avisar por Bluetooth.
  bool hasFired(DateTime now) {
    if (!enabled || repeat != AlarmRepeat.once || armedAt == null) return false;
    final armed = armedAt!;
    var trigger = DateTime(armed.year, armed.month, armed.day, time.hour, time.minute);
    // Si a esa hora del mismo día ya había pasado al activarla, suena al día siguiente
    if (!trigger.isAfter(armed)) {
      trigger = DateTime(armed.year, armed.month, armed.day + 1, time.hour, time.minute);
    }
    return !now.isBefore(trigger);
  }

  /// Formatea la hora como string (HH:MM AM/PM)
  String get formattedTime {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = isPM ? 'PM' : 'AM';
    return '$hour:$minute $period';
  }

  /// Convierte la alarma a Map para almacenamiento
  Map<String, dynamic> toJson() {
    return {
      'slot': slot,
      'hour': time.hour,
      'minute': time.minute,
      'isPM': isPM,
      'repeat': repeat.value,
      'sound': sound.value,
      'enabled': enabled,
      if (armedAt != null) 'armedAt': armedAt!.millisecondsSinceEpoch,
    };
  }

  /// Crea una alarma desde un Map almacenado
  factory Alarm.fromJson(Map<String, dynamic> json) {
    return Alarm(
      slot: json['slot'] as int,
      time: TimeOfDay(
        hour: json['hour'] as int,
        minute: json['minute'] as int,
      ),
      isPM: json['isPM'] as bool,
      repeat: AlarmRepeat.fromValue(json['repeat'] as int),
      sound: AlarmSound.fromValue(json['sound'] as int),
      enabled: json['enabled'] as bool,
      armedAt: json['armedAt'] is int
          ? DateTime.fromMillisecondsSinceEpoch(json['armedAt'] as int)
          : null,
    );
  }

  @override
  String toString() {
    return 'Alarm(slot: $slot, time: $formattedTime, repeat: ${repeat.displayName}, sound: ${sound.displayName}, enabled: $enabled)';
  }
}

/// Patrón de repetición de alarma
enum AlarmRepeat {
  once(0, 'Once'),
  mondayFriday(1, 'Monday - Friday'),
  weekends(2, 'Weekends (Sat - Sun)'), // verificado en la bocina: muestra fin de semana
  everyDay(3, 'Every Day');

  final int value;
  final String displayName;

  const AlarmRepeat(this.value, this.displayName);

  /// Obtiene el enum por su valor
  static AlarmRepeat fromValue(int value) {
    return AlarmRepeat.values.firstWhere(
      (e) => e.value == value,
      orElse: () => AlarmRepeat.once,
    );
  }
}

/// Fuente de audio de la alarma (3 bits).
///
/// Solo las fuentes que funcionan en el MT2000 (verificado en la bocina,
/// 2026-11-10). Los demás valores encienden la bocina sin que suene la alarma:
/// 2 USB, 4 AM y 7 Calming (sin sonido), 3 Aux In (se queda anunciando el
/// cambio de fuente) y 5 Bluetooth (no cambia de fuente).
enum AlarmSound {
  sound1(0, 'Sound 1'),
  fm(1, 'FM'),
  sound2(6, 'Sound 2');

  final int value;
  final String displayName;

  const AlarmSound(this.value, this.displayName);

  /// Obtiene el enum por su valor (un valor no soportado vuelve a Sound 1)
  static AlarmSound fromValue(int value) {
    return AlarmSound.values.firstWhere(
      (e) => e.value == value,
      orElse: () => AlarmSound.sound1,
    );
  }

  /// Obtiene el icono correspondiente
  IconData get icon {
    switch (this) {
      case AlarmSound.sound1:
      case AlarmSound.sound2:
        return Icons.music_note;
      case AlarmSound.fm:
        return Icons.radio;
    }
  }
}
