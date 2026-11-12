/// UUIDs de servicios y características BLE para dispositivos Monster Zone
/// Obtenidos mediante ingeniería inversa con nRF Connect
/// Dispositivo: Monster Zone MT2000 (Matches)
/// MAC: AC:9A:22:9B:0C:6B
/// Firmware: 1.3.8
class BleUuids {
  // ═══════════════════════════════════════════════════════════════
  // SERVICIOS ESTÁNDAR DE BLUETOOTH
  // ═══════════════════════════════════════════════════════════════

  static const String genericAccess = "00001800-0000-1000-8000-00805f9b34fb";
  static const String genericAttribute = "00001801-0000-1000-8000-00805f9b34fb";
  static const String deviceInformation = "0000180a-0000-1000-8000-00805f9b34fb";

  /// Servicio OTA (Over-The-Air updates)
  static const String otaService = "0000fee8-0000-1000-8000-00805f9b34fb";

  // ═══════════════════════════════════════════════════════════════
  // SERVICIOS PERSONALIZADOS MONSTER ZONE
  // ═══════════════════════════════════════════════════════════════

  /// Servicio D0 - Sistema y Estado
  /// Contiene: estado del sistema, volumen guardado
  static const String monsterServiceD0 = "616b445f-a99d-c28d-3045-11a4d0ff0000";

  /// Servicio D1 - Control de Volumen
  /// Contiene: configuración de volumen en tiempo real
  static const String monsterServiceD1 = "616b445f-a99d-c28d-3045-11a4d1ff0000";

  /// Servicio D2 - Ecualizador y Efectos de Luz
  /// Contiene: configuración de EQ, efectos visuales
  static const String monsterServiceD2 = "616b445f-a99d-c28d-3045-11a4d2ff0000";

  /// Servicio D3 - Control de Luces
  /// Contiene: configuración de iluminación LED
  static const String monsterServiceD3 = "616b445f-a99d-c28d-3045-11a4d3ff0000";

  /// Servicio D5 - Reloj (Clock Set)
  /// Contiene: sincronización de hora
  static const String monsterServiceD5 = "616b445f-a99d-c28d-3045-11a4d5ff0000";

  /// Servicio D6 - Alarmas (Alarm Clock Set)
  /// Contiene: configuración de alarmas
  static const String monsterServiceD6 = "616b445f-a99d-c28d-3045-11a4d6ff0000";

  /// Servicio D8 - Pass-Through / Comunicación
  /// Contiene: comandos de comunicación directa
  static const String monsterServiceD8 = "616b445f-a99d-c28d-3045-11a4d8ff0000";

  /// Lista de todos los servicios Monster Zone para filtrado
  static const List<String> allMonsterServices = [
    monsterServiceD0,
    monsterServiceD1,
    monsterServiceD2,
    monsterServiceD3,
    monsterServiceD6,
    monsterServiceD8,
  ];

  // ═══════════════════════════════════════════════════════════════
  // CARACTERÍSTICAS - DEVICE INFORMATION (0x180A)
  // ═══════════════════════════════════════════════════════════════

  static const String deviceNameChar = "00002a00-0000-1000-8000-00805f9b34fb";
  static const String manufacturerNameChar = "00002a29-0000-1000-8000-00805f9b34fb"; // "Matches"
  static const String modelNumberChar = "00002a24-0000-1000-8000-00805f9b34fb"; // "MT2000"
  static const String firmwareRevisionChar = "00002a26-0000-1000-8000-00805f9b34fb"; // "1.3.8"
  static const String hardwareRevisionChar = "00002a27-0000-1000-8000-00805f9b34fb"; // "1.0.0"
  static const String softwareRevisionChar = "00002a28-0000-1000-8000-00805f9b34fb"; // "1.0.7"

  // ═══════════════════════════════════════════════════════════════
  // CARACTERÍSTICAS - SERVICIO D0 (SISTEMA)
  // ═══════════════════════════════════════════════════════════════

  /// Característica: sys_st_wrvol_rd (WRITE)
  /// Escribe configuración de sistema y volumen guardado
  static const String d0SystemWriteChar = "f793f4fa-b2d3-7aa0-e746-99ebd1ff0000";

  /// Característica: sys_st_rdsys_st_w (READ, NOTIFY)
  /// Lee estado del sistema
  /// Valor actual: 84-03-7D-0A
  static const String d0SystemReadChar = "1b55bfe9-4be8-79b6-d245-9c52d2ff0000";

  // ═══════════════════════════════════════════════════════════════
  // CARACTERÍSTICAS - SERVICIO D1 (VOLUMEN)
  // ═══════════════════════════════════════════════════════════════

  /// Característica: vol_wreq_set_rd (WRITE)
  /// Escribe solicitud de cambio de volumen
  /// ⭐ IMPORTANTE: Usa esta para controlar el volumen
  static const String d1VolumeWriteChar = "00ce52b4-ee94-6995-c546-2c54d3ff0000";

  /// Característica: vol_rdvol_wreq_s (READ, NOTIFY)
  /// Lee el volumen actual
  /// Valor actual: 0D-00-00 (volumen 13)
  static const String d1VolumeReadChar = "3d5bc106-770f-54b9-eb4d-650cd4ff0000";

  // ═══════════════════════════════════════════════════════════════
  // CARACTERÍSTICAS - SERVICIO D2 (ECUALIZADOR)
  // ═══════════════════════════════════════════════════════════════

  /// Característica: eq_set_wrlight_se (WRITE)
  /// Escribe configuración de ecualizador y efectos de luz
  static const String d2EqWriteChar = "f043f959-5d65-c496-dd40-573ad5ff0000";

  /// Característica: eq_set_rdeq_set_w (READ, NOTIFY)
  /// Lee configuración actual del ecualizador
  /// Valor actual: 05-00-00-00-00-77
  static const String d2EqReadChar = "05036cca-b580-35a5-7845-eacbd6ff0000";

  // ═══════════════════════════════════════════════════════════════
  // CARACTERÍSTICAS - SERVICIO D3 (LUCES)
  // ═══════════════════════════════════════════════════════════════

  /// Característica: light_set_wrcloc (WRITE)
  /// Escribe configuración de luces LED
  static const String d3LightWriteChar = "19227660-0dc6-e6b3-744d-2cbfd9ff0000";

  /// Característica: light_set_rdligh (READ, NOTIFY)
  /// Lee configuración actual de luces
  /// Valor actual: 00-00-00-00-00-00 (luces apagadas)
  static const String d3LightReadChar = "a7bb3208-2378-0986-0c4d-f52bdaff0000";

  // ═══════════════════════════════════════════════════════════════
  // CARACTERÍSTICAS - SERVICIO D5 (RELOJ)
  // ═══════════════════════════════════════════════════════════════

  /// Característica: clock_set_wr (WRITE)
  /// Escribe sincronización de hora
  /// Formato: [YY][(DayOfWeek<<4)|MM][DD][HH][mm][SS]
  static const String d5ClockWriteChar = "1dbcfc27-9bf0-7893-0149-55a4dbff0000";

  /// Característica de lectura del reloj (READ, NOTIFY), handle 0x0047
  /// Confirmada por captura HCI. Devuelve siempre 05-00-00-00-00-00:
  /// no refleja la hora actual de la bocina
  static const String d5ClockReadChar = "b3c281ef-12dd-cdb3-1e4a-4b65dcff0000";

  // ═══════════════════════════════════════════════════════════════
  // CARACTERÍSTICAS - SERVICIO D6 (ALARMAS)
  // ═══════════════════════════════════════════════════════════════

  /// Característica: alarmclock_set_wr (WRITE)
  /// Escribe configuración de alarmas
  static const String d6AlarmWriteChar = "28b6c76d-12c9-b0b2-cb41-ea96ddff0000";

  /// Característica: alarmclock_set_rd (READ, NOTIFY)
  /// Lee configuración de alarmas
  /// Valor actual: 00-05-00-00-00-00
  /// Handle 0x004f (confirmado por captura HCI). Devuelve siempre ese valor:
  /// no refleja las alarmas guardadas, no sirve para verificar escrituras
  static const String d6AlarmReadChar = "1ef50cc1-7c44-9a85-a74e-acfddeff0000";

  // ═══════════════════════════════════════════════════════════════
  // CARACTERÍSTICAS - SERVICIO D8 (PASS-THROUGH)
  // ═══════════════════════════════════════════════════════════════

  /// Característica: pt_wr (WRITE)
  /// Escribe comandos pass-through
  static const String d8PassThroughWriteChar = "686a2964-79c0-c39c-f044-697ce1ff0000";

  /// Característica: pt_rdpt_wr (READ, NOTIFY)
  /// Lee respuestas de comandos pass-through
  static const String d8PassThroughReadChar = "c0944b67-c113-d380-f74c-ee56e3ff0000";

  // ═══════════════════════════════════════════════════════════════
  // OTA (ACTUALIZACIONES)
  // ═══════════════════════════════════════════════════════════════

  /// OTAS v1.11 OTA TX (NOTIFY)
  static const String otaNotifyChar = "003784cf-f7e3-55b4-6c4c-9fd140100a16";

  /// OTA RX (WRITE NO RESPONSE)
  static const String otaWriteChar = "013784cf-f7e3-55b4-6c4c-9fd140100a16";

  // ═══════════════════════════════════════════════════════════════
  // CONSTANTES DE ECUALIZADOR
  // ═══════════════════════════════════════════════════════════════

  /// Volumen máximo del dispositivo Monster Zone
  static const int maxVolume = 32;

  /// Presets de Ecualizador (confirmados por usuario con app oficial)
  /// Handle: 0x0034 (descubierto en test3.txt)
  /// Formato: [preset, 0x00, 0x00, 0x00, 0x00, 0x00]
  static const int eqFlat = 0;      // EQ-1: Flat
  static const int eqJazz = 1;      // EQ-2: Jazz
  static const int eqRock = 2;      // EQ-3: Rock
  static const int eqPop = 3;       // EQ-4: Pop
  static const int eqClassic = 4;   // EQ-5: Classic
  static const int eqDefault = 5;   // EQ-6: Default

  // ═══════════════════════════════════════════════════════════════
  // CONSTANTES DE MODOS DE ENTRADA
  // ═══════════════════════════════════════════════════════════════

  /// Modos de Entrada (confirmados por usuario - test3.txt)
  /// Handle: 0x0024 (Sistema)
  /// Estos comandos cambian la fuente de audio
  static const int modeBluetooth = 0x81; // Modo Bluetooth
  static const int modeAux = 0x82;       // Modo AUX
  static const int modeRadio = 0x84;     // Modo Radio FM

  // Comando de encendido (confirmado por usuario)
  static const int commandPower = 0x80;  // Encendido/Apagado del dispositivo

  // Comandos desconocidos
  static const int command83 = 0x83;     // 83 00 00: muestra la fuente actual en la pantalla (verificado)
  static const int command85 = 0x85;     // 85 00 00: cambia a Radio FM y pone el EQ en Flat (verificado)

  // ═══════════════════════════════════════════════════════════════
  // ESTADO DE ENCENDIDO (POWER STATE)
  // ═══════════════════════════════════════════════════════════════

  /// Comando para encender el dispositivo
  /// Handle: 0x0024 (Write)
  /// Valor: 80 FA EA (3 bytes sin checksum) o 80 FA EA 00 (4 bytes con checksum)
  static List<int> get powerOnCommand => [0x80, 0xFA, 0xEA];

  /// Comando para poner el dispositivo en standby
  /// Handle: 0x0024 (Write)
  /// Valor: 80 AE BF (3 bytes sin checksum) o 80 AE BF 00 (4 bytes con checksum)
  static List<int> get standbyCommand => [0x80, 0xAE, 0xBF];

  /// Detecta si el dispositivo está en standby basado en la notificación del sistema
  /// Handle: 0x0027 (Notify)
  /// Notificación de standby: 80 AE BF 0A
  /// Notificación de power ON: 8x xx xx 0A (donde 8x = 81/82/84/85 = modo activo)
  static bool isStandbyNotification(List<int> value) {
    if (value.length < 3) return false;
    return value[0] == 0x80 && value[1] == 0xAE && value[2] == 0xBF;
  }

  /// Detecta si el dispositivo está encendido basado en la notificación del sistema
  /// Cualquier modo activo (Bluetooth=0x81, AUX=0x82, FM=0x84, etc.) indica power ON
  static bool isPowerOnNotification(List<int> value) {
    if (value.isEmpty) return false;
    final firstByte = value[0];
    // Modos activos: 0x81 (BT), 0x82 (AUX), 0x84 (FM), 0x85 (desconocido)
    return firstByte == 0x81 || firstByte == 0x82 || firstByte == 0x84 || firstByte == 0x85;
  }

  // ═══════════════════════════════════════════════════════════════
  // CONSTANTES DE LUCES RGB (HANDLE 0x003c)
  // ═══════════════════════════════════════════════════════════════

  /// Control de Luces LED WRGB
  /// Handle: 0x003c (Write), 0x003f (Read/Notify)
  ///
  /// FORMATO CONFIRMADO (notificaciones del botón físico):
  /// [W, R, G, B, 0x02, Modo, Brillo]
  ///
  /// Mapeo de canales (RANGO 0-100):
  /// - Byte 0: W (LED Blanco) - 0-100 (0x00-0x64)
  /// - Byte 1: R (Rojo) - 0-100 (0x00-0x64)
  /// - Byte 2: G (Verde) - 0-100 (0x00-0x64)
  /// - Byte 3: B (Azul) - 0-100 (0x00-0x64)
  /// - Byte 4: Constante (0x02)
  /// - Byte 5: Modo/Preset (0x00=OFF, 0x01=Ruleta, 0x02-0x08=Presets, 0x09=Personalizado)
  /// - Byte 6: Brillo global - 0-100 (0x00-0x64)
  ///
  /// NOTA IMPORTANTE: A diferencia de RGB estándar (0-255), esta bocina usa 0-100

  // Valores de intensidad comunes (escala 0-100)
  static const int colorOff = 0x00;       // Apagado (0)
  static const int colorLow = 0x0A;       // Intensidad baja (10)
  static const int colorMedium = 0x32;    // Intensidad media (50)
  static const int colorHigh = 0x64;      // Intensidad alta (100)
  static const int colorMax = 0x64;       // Intensidad máxima (100)

  /// Convierte valor RGB estándar (0-255) a formato Monster Zone (0-100)
  static int rgbToMonster(int value) {
    return ((value / 255) * 100).round().clamp(0, 100);
  }

  /// Crea un comando WRGB con valores en escala Monster Zone (0-100)
  ///
  /// FORMATO: [W, R, G, B, 0x02, Modo, Brillo]
  /// - Todos los valores de color usan escala 0-100 (NO 0-255)
  ///
  /// [w] Blanco: 0-100 (Byte 0) - LED blanco independiente
  /// [r] Rojo: 0-100 (Byte 1)
  /// [g] Verde: 0-100 (Byte 2)
  /// [b] Azul: 0-100 (Byte 3)
  /// [mode] Modo/Preset (Byte 5): 0x00=OFF, 0x01=Ruleta, 0x02-0x08=Presets, 0x09=Personalizado
  /// [brightness] Brillo global: 0-100 (Byte 6)
  static List<int> createRgbCommand({
    int w = 0,
    required int r,
    required int g,
    required int b,
    int mode = 0x09,
    int brightness = 100,
  }) {
    return [
      w.clamp(0, 100),            // Byte 0: W (LED Blanco)
      r.clamp(0, 100),            // Byte 1: R (Rojo)
      g.clamp(0, 100),            // Byte 2: G (Verde)
      b.clamp(0, 100),            // Byte 3: B (Azul)
      0x02,                       // Byte 4: Constante
      mode.clamp(0, 255),         // Byte 5: Modo/Preset
      brightness.clamp(0, 100),   // Byte 6: Brillo global
    ];
  }

  /// Crea un comando RGB desde valores estándar (0-255)
  ///
  /// Esta función convierte automáticamente de RGB estándar (0-255)
  /// al formato Monster Zone (0-100) para facilitar el uso con color pickers.
  ///
  /// [r] Rojo: 0-255 (se convertirá a 0-100)
  /// [g] Verde: 0-255 (se convertirá a 0-100)
  /// [b] Azul: 0-255 (se convertirá a 0-100)
  /// [w] Blanco: 0-255 (se convertirá a 0-100), default 0
  /// [brightness] Brillo: 0-255 (se convertirá a 0-100), default 255
  /// [mode] Modo/Preset (sin conversión), default 0x09
  static List<int> createRgbCommandFromStandard({
    required int r,
    required int g,
    required int b,
    int w = 0,
    int brightness = 255,
    int mode = 0x09,
  }) {
    return createRgbCommand(
      w: rgbToMonster(w),
      r: rgbToMonster(r),
      g: rgbToMonster(g),
      b: rgbToMonster(b),
      brightness: rgbToMonster(brightness),
      mode: mode,
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // PRESETS DE COLORES (confirmados por notificaciones del botón físico)
  // ═══════════════════════════════════════════════════════════════

  /// Preset 2: Rojo Puro
  /// Notificación: 00 64 00 00 02 02 64
  static List<int> get colorPresetRed => createRgbCommand(
        r: 100,
        g: 0,
        b: 0,
        mode: 0x02,
      );

  /// Preset 3: Azul Puro
  /// Notificación: 00 00 00 64 02 03 64
  static List<int> get colorPresetBlue => createRgbCommand(
        r: 0,
        g: 0,
        b: 100,
        mode: 0x03,
      );

  /// Preset 4: Verde Puro
  /// Notificación: 00 00 64 00 02 04 64
  static List<int> get colorPresetGreen => createRgbCommand(
        r: 0,
        g: 100,
        b: 0,
        mode: 0x04,
      );

  /// Preset 5: Magenta (Rojo + Azul)
  /// Notificación: 00 64 00 64 02 05 64
  static List<int> get colorPresetMagenta => createRgbCommand(
        r: 100,
        g: 0,
        b: 100,
        mode: 0x05,
      );

  /// Preset 6: Naranja (Rojo + Verde)
  /// Notificación: 00 64 64 00 02 06 64
  /// NOTA: La app original llama a esto "Amarillo", pero la bocina muestra Naranja
  static List<int> get colorPresetYellow => createRgbCommand(
        r: 100,
        g: 100,
        b: 0,
        mode: 0x06,
      );

  /// Preset 7: Cyan (Verde + Azul)
  /// Notificación: 00 00 64 64 02 07 64
  static List<int> get colorPresetCyan => createRgbCommand(
        r: 0,
        g: 100,
        b: 100,
        mode: 0x07,
      );

  /// Preset 8: Rosa Claro/Blanco (WRGB todos activos)
  /// Notificación: 64 64 64 64 02 08 64
  /// NOTA: Este preset usa el LED blanco (W) además de RGB
  static List<int> get colorPresetPink => createRgbCommand(
        w: 100,
        r: 100,
        g: 100,
        b: 100,
        mode: 0x08,
      );

  /// OFF: Apagar luces
  /// Notificación: 00 00 00 00 00 00 00
  static List<int> get colorOff7Bytes => createRgbCommand(
        r: 0,
        g: 0,
        b: 0,
        mode: 0x00,
        brightness: 0,
      );

  // ═══════════════════════════════════════════════════════════════
  // CONSTANTES DE HANDLE 0x002c (FUNCIÓN DESCONOCIDA)
  // ═══════════════════════════════════════════════════════════════

  /// Handle 0x002c - Función desconocida (3 bytes)
  /// Posible: Standby, Sleep, o Función especial
  static const int cmd002cNormal = 0x00;    // Comando 00-00-00 (más común)
  static const int cmd002cSpecial = 0x20;   // Comando 20-00-00 (especial)

  // ═══════════════════════════════════════════════════════════════
  // RADIO FM - CONTROL DE FRECUENCIA (Handle 0x0024)
  // ═══════════════════════════════════════════════════════════════

  /// Convierte frecuencia FM (MHz) a comando completo
  ///
  /// Rango soportado: 87.5 - 108.0 FM
  /// Incremento: 0.1 MHz
  ///
  /// PROTOCOLO DUAL:
  /// - 87.5-108.0 MHz: [0x84, 0x03, XX, 0x00] donde XX = ((freq - 87.5) / 0.1) + 0x6B
  /// - 102.4-108.0 MHz: [0x84, 0x04, XX, 0x00] donde XX = ((freq - 102.4) / 0.1)
  static List<int> createFmTuneCommand(double frequencyMHz) {
    // Validar rango
    if (frequencyMHz < 87.5 || frequencyMHz > 108.0) {
      throw ArgumentError(
        'Frecuencia fuera de rango: $frequencyMHz MHz. '
        'Rango válido: 87.5 - 108.0 FM'
      );
    }

    int freqByte;
    int protocolByte;

    if (frequencyMHz <= 102.3) {
      // Rango bajo: 87.5-102.3 MHz usando protocolo 0x03
      freqByte = ((frequencyMHz - 87.5) / 0.1).round() + 0x6B;
      freqByte = freqByte.clamp(0x6B, 0xFF);
      protocolByte = 0x03;
    } else {
      // Rango alto: 102.4-108.0 MHz usando protocolo 0x04
      freqByte = ((frequencyMHz - 102.4) / 0.1).round();
      freqByte = freqByte.clamp(0x00, 0x38); // 0x38 = 108.0 MHz
      protocolByte = 0x04;
    }

    return [0x84, protocolByte, freqByte, 0x00];
  }

  /// Convierte notificación FM a frecuencia (MHz)
  ///
  /// Soporta ambos protocolos:
  /// - [0x84, 0x03, XX, 0x0a]: 87.5-108.0 MHz
  /// - [0x84, 0x04, XX, 0x0a]: 102.4-108.0 MHz
  static double? parseFmNotification(List<int> value) {
    if (value.length < 3) return null;
    if (value[0] != 0x84) return null;

    final protocolByte = value[1];
    final freqByte = value[2];

    if (protocolByte == 0x03) {
      // Rango bajo: 87.5-108.0 MHz
      if (freqByte < 0x6B || freqByte > 0xFF) return null;
      return 87.5 + (freqByte - 0x6B) * 0.1;
    } else if (protocolByte == 0x04) {
      // Rango alto: 102.4-108.0 MHz
      if (freqByte > 0x38) return null;
      return 102.4 + freqByte * 0.1;
    }

    return null;
  }

  /// Convierte frecuencia FM (MHz) a byte de comando (legacy - mantener compatibilidad)
  ///
  /// NOTA: Solo funciona para rango 87.5-108.0 MHz
  /// Para rango completo usar createFmTuneCommand()
  static int frequencyToFmByte(double frequencyMHz) {
    if (frequencyMHz < 87.5 || frequencyMHz > 108.0) {
      throw ArgumentError(
        'Frecuencia fuera de rango: $frequencyMHz MHz. '
        'Rango válido: 87.5 - 108.0 FM'
      );
    }

    final freqByte = ((frequencyMHz - 87.5) / 0.1).round() + 0x6B;
    return freqByte.clamp(0x6B, 0xFF);
  }

  /// Convierte byte de comando a frecuencia FM (MHz) (legacy - mantener compatibilidad)
  ///
  /// NOTA: Solo funciona para rango 87.5-108.0 MHz
  /// Para rango completo usar parseFmNotification()
  static double fmByteToFrequency(int freqByte) {
    if (freqByte < 0x6B || freqByte > 0xFF) {
      throw ArgumentError(
        'Byte de frecuencia inválido: 0x${freqByte.toRadixString(16)}. '
        'Rango válido: 0x6B - 0xFF'
      );
    }

    return 87.5 + (freqByte - 0x6B) * 0.1;
  }

  // ═══════════════════════════════════════════════════════════════
  // RELOJ (D5)
  // ═══════════════════════════════════════════════════════════════

  /// Comando de reloj (6 bytes): [YY, (díaSemanaISO << 4) | mes, día, hora, min, seg]
  ///
  /// La hora va en 24 h (0-23). El bit 7 de la hora elige el formato de la
  /// pantalla: 1 = 24 h, 0 = 12 h (verificado en la bocina, 2026-11-10).
  /// La bocina no informa el formato, así que cada sincronización lo impone.
  static List<int> createClockCommand(DateTime now, {bool use24h = false}) {
    return [
      now.year - 2000,
      (now.month & 0x0F) | ((now.weekday & 0x0F) << 4), // ISO: 1=lun … 7=dom
      now.day,
      now.hour | (use24h ? 0x80 : 0x00),
      now.minute,
      now.second,
    ];
  }

  // ═══════════════════════════════════════════════════════════════
  // ECUALIZADOR - BYTE DE TONO (byte 6)
  // ═══════════════════════════════════════════════════════════════

  /// Byte 6 del EQ: dos ajustes de tono, uno por nibble (probablemente bass y
  /// treble). Cada nibble va de 1 a 13 = −6…+6, con 7 = 0.
  /// Verificado en la bocina (captura HCI, 2026-11-10).
  static const int eqToneNeutral = 0x77;

  /// Un nibble fuera de 1–13 (por ejemplo 0x00) hace que la bocina emita un
  /// pitido agudo muy fuerte: nunca enviarlo.
  static bool isValidEqTone(int tone) {
    if (tone < 0 || tone > 0xFF) return false;
    final hi = tone >> 4;
    final lo = tone & 0x0F;
    return hi >= 1 && hi <= 13 && lo >= 1 && lo <= 13;
  }

  /// Rango de cada ajuste de tono (bass y treble)
  static const int eqToneMin = -6;
  static const int eqToneMax = 6;

  /// Treble (agudos, "t" en la pantalla) = nibble alto − 7
  static int eqTreble(int tone) => (tone >> 4) - 7;

  /// Bass (graves, "b" en la pantalla) = nibble bajo − 7
  static int eqBass(int tone) => (tone & 0x0F) - 7;

  /// Arma el byte de tono; cada valor se recorta a −6…+6
  static int eqToneFrom({required int treble, required int bass}) {
    final t = treble.clamp(eqToneMin, eqToneMax) + 7;
    final b = bass.clamp(eqToneMin, eqToneMax) + 7;
    return (t << 4) | b;
  }

  /// Comando de EQ (7 bytes) que conserva el tono actual.
  /// Un [tone] inválido se reemplaza por [eqToneNeutral].
  static List<int> createEqCommand(int preset, {int tone = eqToneNeutral}) {
    return [preset, 0x00, 0x00, 0x00, 0x00, 0x00, isValidEqTone(tone) ? tone : eqToneNeutral];
  }

  /// Redondea frecuencia al incremento más cercano (0.1 MHz)
  static double roundFmFrequency(double frequencyMHz) {
    return (frequencyMHz * 10).round() / 10.0;
  }
}
