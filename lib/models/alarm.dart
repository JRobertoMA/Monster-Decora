import 'package:flutter/material.dart';

/// Modelo de alarma para Monster Zone speaker
class Alarm {
  final int slot; // 1 o 2
  final TimeOfDay time; // Hora y minutos
  final bool isPM; // AM/PM
  final AlarmRepeat repeat; // Patrón de repetición
  final AlarmSound sound; // Fuente de audio
  final bool enabled; // Activa/Desactivada
  final SleepMode sleep; // Sleep timer

  Alarm({
    required this.slot,
    required this.time,
    required this.isPM,
    required this.repeat,
    required this.sound,
    this.enabled = false,
    this.sleep = SleepMode.off,
  });

  /// Convierte AMBAS alarmas a bytes según el protocolo BLE
  /// El protocolo requiere enviar siempre ambos slots en cada comando de 6 bytes
  static List<int> toBytes({Alarm? slot1, Alarm? slot2}) {
    List<int> cmd = [0, 0, 0, 0, 0, 0];

    // DEBUGGING
    print('🔵 toBytes() called:');
    print('  Slot1: ${slot1 != null ? "${slot1.time.hour}:${slot1.time.minute} enabled=${slot1.enabled}" : "null"}');
    print('  Slot2: ${slot2 != null ? "${slot2.time.hour}:${slot2.time.minute} enabled=${slot2.enabled}" : "null"}');

    // Crear alarmas vacías si no existen
    // La app original usa 22:30 (10:30 PM) como placeholder para slots vacíos
    slot1 ??= Alarm(
      slot: 1,
      time: const TimeOfDay(hour: 10, minute: 30),
      isPM: false,
      repeat: AlarmRepeat.once,
      sound: AlarmSound.sound1,
      enabled: false,
      sleep: SleepMode.off,
    );

    slot2 ??= Alarm(
      slot: 2,
      time: const TimeOfDay(hour: 22, minute: 30), // 10:30 PM como la app original
      isPM: false,
      repeat: AlarmRepeat.once,
      sound: AlarmSound.sound1,
      enabled: false,
      sleep: SleepMode.off,
    );

    // IMPORTANTE: El protocolo usa formato 12 horas (1-12) con bit PM en bit 7
    // Convertir TimeOfDay.hour (0-23) a formato 12h
    int hour12Slot1 = slot1.time.hour;
    bool isPMSlot1 = slot1.time.hour >= 12;
    if (hour12Slot1 == 0) {
      hour12Slot1 = 12; // Medianoche = 12 AM
    } else if (hour12Slot1 > 12) {
      hour12Slot1 -= 12; // Convertir a formato 12h PM
    }

    int hour12Slot2 = slot2.time.hour;
    bool isPMSlot2 = slot2.time.hour >= 12;
    if (hour12Slot2 == 0) {
      hour12Slot2 = 12; // Medianoche = 12 AM
    } else if (hour12Slot2 > 12) {
      hour12Slot2 -= 12; // Convertir a formato 12h PM
    }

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

    // Byte 1: Hora de Slot 2 (formato 12h: 1-12)
    cmd[1] = hour12Slot2;
    if (isPMSlot2) cmd[1] |= 0x80; // Bit 7 = PM

    // Byte 2: Minutos de Slot 2
    cmd[2] = slot2.time.minute;

    // Byte 3: Hora de Slot 1 (formato 12h: 1-12)
    cmd[3] = hour12Slot1;
    if (isPMSlot1) cmd[3] |= 0x80; // Bit 7 = PM

    // Byte 4: Minutos de Slot 1
    cmd[4] = slot1.time.minute;

    // Byte 5: Patrones de Repetición y Sleep Mode
    // Bits 7-6: Repeat Slot 1
    // Bits 5-4: Repeat Slot 2
    // Bits 3-0: Sleep Mode (usamos el de Slot 1)
    int byte5 = 0;
    byte5 |= ((slot1.repeat.value & 0x03) << 6); // Bits 7-6 para Slot 1
    byte5 |= ((slot2.repeat.value & 0x03) << 4); // Bits 5-4 para Slot 2
    byte5 |= (slot1.sleep.value & 0x0F);         // Bits 3-0 para Sleep Mode

    cmd[5] = byte5;

    // DEBUGGING: Mostrar comando generado
    final hexCmd = cmd.map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ');
    print('🔵 Generated command: $hexCmd');
    print('  Byte 0: ${cmd[0].toRadixString(2).padLeft(8, '0')} (0x${cmd[0].toRadixString(16).padLeft(2, '0')})');
    print('  Byte 1 (Slot2): $hour12Slot2:${slot2.time.minute.toString().padLeft(2, '0')} ${isPMSlot2 ? 'PM' : 'AM'} (0x${cmd[1].toRadixString(16).padLeft(2, '0')})');
    print('  Byte 2 (Slot2 min):  ${cmd[2]}');
    print('  Byte 3 (Slot1): $hour12Slot1:${slot1.time.minute.toString().padLeft(2, '0')} ${isPMSlot1 ? 'PM' : 'AM'} (0x${cmd[3].toRadixString(16).padLeft(2, '0')})');
    print('  Byte 4 (Slot1 min):  ${cmd[4]}');
    print('  Byte 5: ${cmd[5].toRadixString(2).padLeft(8, '0')} (0x${cmd[5].toRadixString(16).padLeft(2, '0')})');

    return cmd;
  }

  /// Crea una copia de la alarma con campos modificados
  Alarm copyWith({
    int? slot,
    TimeOfDay? time,
    bool? isPM,
    AlarmRepeat? repeat,
    AlarmSound? sound,
    bool? enabled,
    SleepMode? sleep,
  }) {
    return Alarm(
      slot: slot ?? this.slot,
      time: time ?? this.time,
      isPM: isPM ?? this.isPM,
      repeat: repeat ?? this.repeat,
      sound: sound ?? this.sound,
      enabled: enabled ?? this.enabled,
      sleep: sleep ?? this.sleep,
    );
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
      'sleep': sleep.value,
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
      sleep: SleepMode.fromValue(json['sleep'] as int),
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
  sundaySaturday(2, 'Sunday - Saturday'),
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

/// Fuente de audio de la alarma
enum AlarmSound {
  sound1(0, 'Sound 1'),
  fm(1, 'FM'),
  usb(2, 'USB'),
  sd(3, 'SD'),
  am(4, 'AM'),
  bluetooth(5, 'Bluetooth'),
  sound2(6, 'Sound 2'),
  calming(7, 'Calming');

  final int value;
  final String displayName;

  const AlarmSound(this.value, this.displayName);

  /// Obtiene el enum por su valor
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
      case AlarmSound.am:
        return Icons.radio;
      case AlarmSound.usb:
        return Icons.usb;
      case AlarmSound.sd:
        return Icons.sd_card;
      case AlarmSound.bluetooth:
        return Icons.bluetooth;
      case AlarmSound.calming:
        return Icons.spa;
    }
  }
}

/// Modo de sleep timer
enum SleepMode {
  off(0, 'Off'),
  min15(1, '15 min'),
  min30(2, '30 min'),
  min45(3, '45 min'),
  min60(4, '60 min'),
  min90(5, '90 min'),
  min120(6, '120 min');

  final int value;
  final String displayName;

  const SleepMode(this.value, this.displayName);

  /// Obtiene el enum por su valor
  static SleepMode fromValue(int value) {
    return SleepMode.values.firstWhere(
      (e) => e.value == value,
      orElse: () => SleepMode.off,
    );
  }
}
