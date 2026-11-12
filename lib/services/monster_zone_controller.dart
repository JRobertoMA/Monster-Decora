import 'dart:async';
import 'dart:developer' as developer;
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'ble_uuids.dart';
import '../models/alarm.dart';

/// Controlador específico para dispositivos Monster Zone
/// Implementa comandos BLE para controlar la bocina
class MonsterZoneController {
  final BluetoothDevice device;

  MonsterZoneController(this.device);

  /// Byte de tono del EQ vigente (bass/treble, ver [BleUuids.createEqCommand]).
  /// Se reenvía en cada cambio de preset.
  int eqTone = BleUuids.eqToneNeutral;

  /// Último tono que INFORMÓ la bocina (lectura o aviso). La bocina aplica las
  /// escrituras de la app, pero este valor solo cambia con sus propios
  /// controles, así que puede quedar viejo (captura HCI, 2026-11-10).
  int eqToneReported = BleUuids.eqToneNeutral;

  /// Procesa un valor de EQ leído o notificado por la bocina.
  ///
  /// Solo un valor DISTINTO del último informado es un cambio real hecho en la
  /// bocina. Al suscribirse, flutter_blue_plus reemite el último valor leído;
  /// tomarlo como cambio pisaría el tono restaurado al conectar.
  void onEqReport(List<int> value) {
    if (value.length < 7 || !BleUuids.isValidEqTone(value[6])) return;
    if (value[6] == eqToneReported) return;
    eqTone = value[6];
    eqToneReported = value[6];
  }

  /// Decide el tono vigente al conectar.
  ///
  /// [savedWritten] / [savedReported]: lo último que escribió la app y lo que
  /// informaba la bocina en ese momento. Si la bocina sigue informando lo
  /// mismo, nadie tocó la perilla desde entonces y vale lo escrito por la app.
  static int resolveEqTone({
    required int reported,
    int? savedWritten,
    int? savedReported,
  }) {
    if (savedWritten != null &&
        savedReported == reported &&
        BleUuids.isValidEqTone(savedWritten)) {
      return savedWritten;
    }
    return reported;
  }

  // ═══════════════════════════════════════════════════════════════
  // CONTROL DE VOLUMEN
  // ═══════════════════════════════════════════════════════════════

  /// Volumen máximo del dispositivo Monster Zone
  static const int maxVolume = 32;

  /// Establece el volumen de la bocina
  /// [volume] debe estar entre 0 y 32 (máximo del dispositivo)
  /// [transition] parámetro opcional para velocidad de transición (0-255)
  ///
  /// Formato descubierto por Wireshark: [volumen, 0x00, transition]
  /// - Ejemplo: 0x320000 = volumen 50
  /// - Ejemplo: 0x00000a = volumen 0 con transición 10ms
  Future<bool> setVolume(int volume, {int transition = 0}) async {
    if (volume < 0 || volume > maxVolume) {
      developer.log(
        'Invalid volume: $volume. Must be between 0 and $maxVolume',
        name: 'MonsterZoneController',
      );
      return false;
    }

    try {
      final services = await device.discoverServices();
      final volumeService = services.firstWhere(
        (s) =>
            s.uuid.toString().toLowerCase() ==
            BleUuids.monsterServiceD1.toLowerCase(),
        orElse: () =>
            throw Exception('Volume service (D1) not found'),
      );

      final volumeChar = volumeService.characteristics.firstWhere(
        (c) =>
            c.uuid.toString().toLowerCase() ==
            BleUuids.d1VolumeWriteChar.toLowerCase(),
        orElse: () =>
            throw Exception('Volume write characteristic not found'),
      );

      // Formato confirmado por Wireshark: [volumen, 0x00, transition]
      // Handle: 0x003c
      // Volumen de 0 a 32 (0x00 a 0x20)
      // Tercer byte: posible velocidad de fade/transición
      final volumeBytes = [volume, 0x00, transition.clamp(0, 255)];

      await volumeChar.write(volumeBytes);

      developer.log(
        'Volume set to $volume/$maxVolume (transition: $transition)',
        name: 'MonsterZoneController',
      );

      return true;
    } catch (e) {
      developer.log(
        'Error setting volume: $e',
        name: 'MonsterZoneController',
      );
      return false;
    }
  }

  /// Convierte un porcentaje (0-100) a nivel de volumen del dispositivo (0-32)
  static int percentToVolume(int percent) {
    if (percent < 0) return 0;
    if (percent > 100) return maxVolume;
    return (percent * maxVolume / 100).round();
  }

  /// Convierte nivel de volumen del dispositivo (0-32) a porcentaje (0-100)
  static int volumeToPercent(int volume) {
    if (volume < 0) return 0;
    if (volume > maxVolume) return 100;
    return (volume * 100 / maxVolume).round();
  }

  /// Lee el volumen actual de la bocina
  /// Retorna un valor entre 0 y 100, o null si hay error
  Future<int?> getVolume() async {
    try {
      final services = await device.discoverServices();
      final volumeService = services.firstWhere(
        (s) =>
            s.uuid.toString().toLowerCase() ==
            BleUuids.monsterServiceD1.toLowerCase(),
        orElse: () =>
            throw Exception('Volume service (D1) not found'),
      );

      final volumeChar = volumeService.characteristics.firstWhere(
        (c) =>
            c.uuid.toString().toLowerCase() ==
            BleUuids.d1VolumeReadChar.toLowerCase(),
        orElse: () =>
            throw Exception('Volume read characteristic not found'),
      );

      final value = await volumeChar.read();

      if (value.isNotEmpty) {
        final volume = value[0]; // Primer byte es el volumen
        developer.log(
          'Current volume: $volume (raw: ${value.map((b) => b.toRadixString(16).padLeft(2, '0')).join('-')})',
          name: 'MonsterZoneController',
        );
        return volume;
      }

      return null;
    } catch (e) {
      developer.log(
        'Error reading volume: $e',
        name: 'MonsterZoneController',
      );
      return null;
    }
  }

  /// Suscribe a cambios de volumen
  /// Retorna un stream que emite el volumen cada vez que cambia
  Stream<int> volumeStream() {
    return _characteristicStream(
      BleUuids.monsterServiceD1,
      BleUuids.d1VolumeReadChar,
    ).map((value) {
      if (value.isNotEmpty) {
        return value[0]; // Primer byte es el volumen
      }
      return 0;
    });
  }

  // ═══════════════════════════════════════════════════════════════
  // CONTROL DE LUCES LED
  // ═══════════════════════════════════════════════════════════════

  /// Modos de luz disponibles
  static const int lightOff = 0;
  static const int lightMode1 = 1;
  static const int lightMode2 = 2;
  static const int lightMode3 = 3;
  static const int lightMode4 = 4;
  static const int lightMode5 = 5;
  static const int lightMode6 = 6;
  static const int lightMode7 = 7;
  static const int lightMode8 = 8;
  static const int lightMode9 = 9;
  static const int lightMode10 = 10;

  /// Establece el estado de las luces LED
  /// [mode] puede ser 0 (apagado) o 1-10 para diferentes efectos
  /// [brightness] intensidad de la luz (0-255), por defecto 255
  /// [red] componente rojo del color (0-255)
  /// [green] componente verde del color (0-255)
  /// [blue] componente azul del color (0-255)
  Future<bool> setLightMode({
    required int mode,
    int brightness = 255,
    int red = 255,
    int green = 255,
    int blue = 255,
  }) async {
    try {
      final services = await device.discoverServices();
      final lightService = services.firstWhere(
        (s) =>
            s.uuid.toString().toLowerCase() ==
            BleUuids.monsterServiceD3.toLowerCase(),
        orElse: () =>
            throw Exception('Light service (D3) not found'),
      );

      final lightChar = lightService.characteristics.firstWhere(
        (c) =>
            c.uuid.toString().toLowerCase() ==
            BleUuids.d3LightWriteChar.toLowerCase(),
        orElse: () =>
            throw Exception('Light write characteristic not found'),
      );

      // Formato: [modo, rojo, verde, azul, brillo, ?]
      // Valor actual leído: 00-00-00-00-00-00 (todo apagado)
      final lightBytes = [
        mode.clamp(0, 255),
        red.clamp(0, 255),
        green.clamp(0, 255),
        blue.clamp(0, 255),
        brightness.clamp(0, 255),
        0x00, // Byte adicional (propósito desconocido)
      ];

      await lightChar.write(lightBytes);

      developer.log(
        'Light mode set to $mode (RGB: $red,$green,$blue, Brightness: $brightness)',
        name: 'MonsterZoneController',
      );

      return true;
    } catch (e) {
      developer.log(
        'Error setting light mode: $e',
        name: 'MonsterZoneController',
      );
      return false;
    }
  }

  /// Apaga las luces LED
  Future<bool> lightsOff() async {
    return setLightMode(mode: lightOff);
  }

  /// Enciende las luces con un color específico
  Future<bool> setLightColor({
    required int red,
    required int green,
    required int blue,
    int brightness = 255,
  }) async {
    return setLightMode(
      mode: lightMode1,
      red: red,
      green: green,
      blue: blue,
      brightness: brightness,
    );
  }

  /// Lee el estado actual de las luces
  Future<Map<String, int>?> getLightState() async {
    try {
      final services = await device.discoverServices();
      final lightService = services.firstWhere(
        (s) =>
            s.uuid.toString().toLowerCase() ==
            BleUuids.monsterServiceD3.toLowerCase(),
        orElse: () =>
            throw Exception('Light service (D3) not found'),
      );

      final lightChar = lightService.characteristics.firstWhere(
        (c) =>
            c.uuid.toString().toLowerCase() ==
            BleUuids.d3LightReadChar.toLowerCase(),
        orElse: () =>
            throw Exception('Light read characteristic not found'),
      );

      final value = await lightChar.read();

      // Mismo formato que los avisos (verificado): [W, R, G, B, 02, preset, brillo]
      if (value.length >= 7) {
        final state = {
          'w': value[0],
          'r': value[1],
          'g': value[2],
          'b': value[3],
          'mode': value[5],
          'brightness': value[6],
        };

        developer.log(
          'Current light state: ${state.toString()}',
          name: 'MonsterZoneController',
        );

        return state;
      }

      return null;
    } catch (e) {
      developer.log(
        'Error reading light state: $e',
        name: 'MonsterZoneController',
      );
      return null;
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // ECUALIZADOR
  // ═══════════════════════════════════════════════════════════════

  /// Establece el preset del ecualizador
  /// [preset] puede ser 0-5 (Normal, Bass, Treble, etc.)
  Future<bool> setEqualizer(int preset) async {
    try {
      final services = await device.discoverServices();
      final eqService = services.firstWhere(
        (s) =>
            s.uuid.toString().toLowerCase() ==
            BleUuids.monsterServiceD2.toLowerCase(),
        orElse: () =>
            throw Exception('EQ service (D2) not found'),
      );

      final eqChar = eqService.characteristics.firstWhere(
        (c) =>
            c.uuid.toString().toLowerCase() ==
            BleUuids.d2EqWriteChar.toLowerCase(),
        orElse: () =>
            throw Exception('EQ write characteristic not found'),
      );

      // Formato: [preset, 00, 00, 00, 00, 00, tono]; el tono se conserva
      // Handle: 0x0034 (7 bytes, NO 6 bytes)
      final eqBytes = BleUuids.createEqCommand(preset, tone: eqTone);

      await eqChar.write(eqBytes);

      final presetNames = ['Flat', 'Jazz', 'Rock', 'Pop', 'Classic', 'Default'];
      developer.log(
        'EQ preset set to $preset (${presetNames[preset]})',
        name: 'MonsterZoneController',
      );

      return true;
    } catch (e) {
      developer.log(
        'Error setting EQ: $e',
        name: 'MonsterZoneController',
      );
      return false;
    }
  }

  /// Lee el preset actual del ecualizador
  Future<int?> getEqualizer() async {
    try {
      final services = await device.discoverServices();
      final eqService = services.firstWhere(
        (s) =>
            s.uuid.toString().toLowerCase() ==
            BleUuids.monsterServiceD2.toLowerCase(),
        orElse: () =>
            throw Exception('EQ service (D2) not found'),
      );

      final eqChar = eqService.characteristics.firstWhere(
        (c) =>
            c.uuid.toString().toLowerCase() ==
            BleUuids.d2EqReadChar.toLowerCase(),
        orElse: () =>
            throw Exception('EQ read characteristic not found'),
      );

      final value = await eqChar.read();

      onEqReport(value);
      if (value.isNotEmpty && value[0] <= 5) {
        final preset = value[0];
        developer.log(
          'Current EQ preset: $preset',
          name: 'MonsterZoneController',
        );
        return preset;
      }

      return null;
    } catch (e) {
      developer.log(
        'Error reading EQ: $e',
        name: 'MonsterZoneController',
      );
      return null;
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // LUCES RGB (Servicio D3)
  // ═══════════════════════════════════════════════════════════════

  /// Establece el color RGB de las luces
  ///
  /// Formato descubierto en Fase 3:
  /// [Byte0, ROJO, VERDE, AZUL, 0x02, 0x09, Brillo]
  ///
  /// [r] Rojo: 0-255 (escala estándar RGB, se convertirá a 0-100)
  /// [g] Verde: 0-255 (escala estándar RGB, se convertirá a 0-100)
  /// [b] Azul: 0-255 (escala estándar RGB, se convertirá a 0-100)
  /// [brightness] Brillo: 0-255 (escala estándar, se convertirá a 0-100, default 255)
  /// [w] Blanco: 0-255 (escala estándar, se convertirá a 0-100, default 0)
  ///
  /// NOTA: Esta función acepta valores RGB estándar (0-255) para facilitar
  /// el uso con color pickers, pero internamente se convierten a 0-100
  /// que es el rango que usa la bocina Monster Zone.
  Future<bool> setRgbColor(int r, int g, int b, {int brightness = 0xFF, int w = 0}) async {
    try {
      final services = await device.discoverServices();
      final lightService = services.firstWhere(
        (s) =>
            s.uuid.toString().toLowerCase() ==
            BleUuids.monsterServiceD3.toLowerCase(),
        orElse: () =>
            throw Exception('Light service (D3) not found'),
      );

      final lightChar = lightService.characteristics.firstWhere(
        (c) =>
            c.uuid.toString().toLowerCase() ==
            BleUuids.d3LightWriteChar.toLowerCase(),
        orElse: () =>
            throw Exception('Light write characteristic not found'),
      );

      // Usar createRgbCommandFromStandard para convertir 0-255 a 0-100
      final rgbBytes = BleUuids.createRgbCommandFromStandard(
        r: r,
        g: g,
        b: b,
        w: w,
        brightness: brightness,
      );

      await lightChar.write(rgbBytes);

      developer.log(
        'RGB color set to R=$r, G=$g, B=$b, W=$w (brightness: $brightness)',
        name: 'MonsterZoneController',
      );

      return true;
    } catch (e) {
      developer.log(
        'Error setting RGB color: $e',
        name: 'MonsterZoneController',
      );
      return false;
    }
  }

  /// Establece un color RGB usando valores en formato Monster (0-100)
  /// Este método es usado internamente cuando se ajusta el brillo
  /// [r], [g], [b], [w] deben estar en rango 0-100
  /// [brightness] es el brillo global (0-100)
  Future<bool> setRgbColorMonster({
    required int r,
    required int g,
    required int b,
    required int w,
    required int brightness,
  }) async {
    try {
      final services = await device.discoverServices();
      final lightService = services.firstWhere(
        (s) =>
            s.uuid.toString().toLowerCase() ==
            BleUuids.monsterServiceD3.toLowerCase(),
        orElse: () =>
            throw Exception('Light service (D3) not found'),
      );

      final lightChar = lightService.characteristics.firstWhere(
        (c) =>
            c.uuid.toString().toLowerCase() ==
            BleUuids.d3LightWriteChar.toLowerCase(),
        orElse: () =>
            throw Exception('Light write characteristic not found'),
      );

      // Usar createRgbCommand directamente con valores Monster (0-100)
      final rgbBytes = BleUuids.createRgbCommand(
        w: w,
        r: r,
        g: g,
        b: b,
        brightness: brightness,
        mode: 0x09, // Modo personalizado
      );

      await lightChar.write(rgbBytes);

      developer.log(
        'RGB (Monster) set to W=$w R=$r G=$g B=$b (brightness: $brightness)',
        name: 'MonsterZoneController',
      );

      return true;
    } catch (e) {
      developer.log(
        'Error setting RGB color (Monster): $e',
        name: 'MonsterZoneController',
      );
      return false;
    }
  }

  /// Establece un preset de color de la app oficial
  ///
  /// [preset] puede ser:
  /// - 1: Ruleta/Cycle (modo de ciclo de colores)
  /// - 2: Rojo
  /// - 3: Azul
  /// - 4: Verde
  /// - 5: Magenta
  /// - 6: Amarillo
  /// - 7: Cyan
  /// - 8: Rosa/Blanco
  Future<bool> setColorPreset(int preset) async {
    try {
      final services = await device.discoverServices();
      final lightService = services.firstWhere(
        (s) =>
            s.uuid.toString().toLowerCase() ==
            BleUuids.monsterServiceD3.toLowerCase(),
        orElse: () =>
            throw Exception('Light service (D3) not found'),
      );

      final lightChar = lightService.characteristics.firstWhere(
        (c) =>
            c.uuid.toString().toLowerCase() ==
            BleUuids.d3LightWriteChar.toLowerCase(),
        orElse: () =>
            throw Exception('Light write characteristic not found'),
      );

      List<int> colorBytes;
      String colorName;

      switch (preset) {
        case 1:
          // Preset 1: Ruleta/Cycle (00 64 00 00 02 01 64)
          colorBytes = [0x00, 0x64, 0x00, 0x00, 0x02, 0x01, 0x64];
          colorName = 'Ruleta/Cycle';
          break;
        case 2:
          colorBytes = BleUuids.colorPresetRed;
          colorName = 'Rojo';
          break;
        case 3:
          colorBytes = BleUuids.colorPresetBlue;
          colorName = 'Azul';
          break;
        case 4:
          colorBytes = BleUuids.colorPresetGreen;
          colorName = 'Verde';
          break;
        case 5:
          colorBytes = BleUuids.colorPresetMagenta;
          colorName = 'Magenta';
          break;
        case 6:
          colorBytes = BleUuids.colorPresetYellow;
          colorName = 'Amarillo';
          break;
        case 7:
          colorBytes = BleUuids.colorPresetCyan;
          colorName = 'Cyan';
          break;
        case 8:
          colorBytes = BleUuids.colorPresetPink;
          colorName = 'Rosa/Blanco';
          break;
        default:
          developer.log(
            'Invalid color preset: $preset (must be 1-8)',
            name: 'MonsterZoneController',
          );
          return false;
      }

      await lightChar.write(colorBytes);

      developer.log(
        'Color preset set to $preset ($colorName)',
        name: 'MonsterZoneController',
      );

      return true;
    } catch (e) {
      developer.log(
        'Error setting color preset: $e',
        name: 'MonsterZoneController',
      );
      return false;
    }
  }

  /// Apaga las luces RGB
  Future<bool> setLightsOff() async {
    try {
      final services = await device.discoverServices();
      final lightService = services.firstWhere(
        (s) =>
            s.uuid.toString().toLowerCase() ==
            BleUuids.monsterServiceD3.toLowerCase(),
        orElse: () =>
            throw Exception('Light service (D3) not found'),
      );

      final lightChar = lightService.characteristics.firstWhere(
        (c) =>
            c.uuid.toString().toLowerCase() ==
            BleUuids.d3LightWriteChar.toLowerCase(),
        orElse: () =>
            throw Exception('Light write characteristic not found'),
      );

      await lightChar.write(BleUuids.colorOff7Bytes);

      developer.log(
        'Lights turned off',
        name: 'MonsterZoneController',
      );

      return true;
    } catch (e) {
      developer.log(
        'Error turning lights off: $e',
        name: 'MonsterZoneController',
      );
      return false;
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // SISTEMA Y ESTADO (Servicio D0)
  // ═══════════════════════════════════════════════════════════════

  /// Lee el estado completo del sistema
  /// Retorna un mapa con información del sistema
  /// Valor leído: 84-03-7D-0A
  Future<Map<String, dynamic>?> getSystemState() async {
    try {
      final services = await device.discoverServices();
      final systemService = services.firstWhere(
        (s) =>
            s.uuid.toString().toLowerCase() ==
            BleUuids.monsterServiceD0.toLowerCase(),
        orElse: () =>
            throw Exception('System service (D0) not found'),
      );

      final systemChar = systemService.characteristics.firstWhere(
        (c) =>
            c.uuid.toString().toLowerCase() ==
            BleUuids.d0SystemReadChar.toLowerCase(),
        orElse: () =>
            throw Exception('System read characteristic not found'),
      );

      final value = await systemChar.read();

      if (value.length >= 4) {
        // Interpretación del estado del sistema
        // Byte 0 (0x84 = 132): Estado general?
        // Byte 1 (0x03 = 3): Modo de operación?
        // Byte 2 (0x7D = 125): ?
        // Byte 3 (0x0A = 10): ?
        final state = {
          'raw': value.map((b) => b.toRadixString(16).padLeft(2, '0')).join('-'),
          'byte0': value[0], // Estado general (0x84 = 132)
          'byte1': value[1], // Posible modo (0x03 = 3)
          'byte2': value[2], // Desconocido (0x7D = 125)
          'byte3': value[3], // Desconocido (0x0A = 10)
          'isPoweredOn': value[0] > 0, // Si byte 0 > 0, está encendido
        };

        developer.log(
          'System state: ${state['raw']}',
          name: 'MonsterZoneController',
        );

        return state;
      }

      return null;
    } catch (e) {
      developer.log(
        'Error reading system state: $e',
        name: 'MonsterZoneController',
      );
      return null;
    }
  }

  /// Escribe configuración del sistema
  ///
  /// Formato descubierto por Wireshark (Handle 0x0024):
  /// [comando, param1, param2]
  ///
  /// Comandos conocidos capturados:
  /// - 0x80, 0xFA, 0xEA
  /// - 0x81, 0xFB, 0xBE
  /// - 0x82, 0xFC, 0xEC
  /// - 0x84, 0x03, 0x6B
  ///
  /// El significado exacto de estos comandos aún está bajo investigación
  Future<bool> writeSystemConfig(List<int> config) async {
    if (config.length != 3) {
      developer.log(
        'Invalid config length: ${config.length}. Must be 3 bytes',
        name: 'MonsterZoneController',
      );
      return false;
    }

    try {
      final services = await device.discoverServices();
      final systemService = services.firstWhere(
        (s) =>
            s.uuid.toString().toLowerCase() ==
            BleUuids.monsterServiceD0.toLowerCase(),
        orElse: () =>
            throw Exception('System service (D0) not found'),
      );

      final systemChar = systemService.characteristics.firstWhere(
        (c) =>
            c.uuid.toString().toLowerCase() ==
            BleUuids.d0SystemWriteChar.toLowerCase(),
        orElse: () =>
            throw Exception('System write characteristic not found'),
      );

      await systemChar.write(config);

      developer.log(
        'System config written: ${config.map((b) => b.toRadixString(16).padLeft(2, '0')).join('-')}',
        name: 'MonsterZoneController',
      );

      return true;
    } catch (e) {
      developer.log(
        'Error writing system config: $e',
        name: 'MonsterZoneController',
      );
      return false;
    }
  }

  /// Envía un comando del sistema con parámetros
  ///
  /// Wrapper de alto nivel para writeSystemConfig
  /// Basado en capturas de Wireshark
  Future<bool> sendSystemCommand(int command, int param1, int param2) async {
    return writeSystemConfig([
      command.clamp(0, 255),
      param1.clamp(0, 255),
      param2.clamp(0, 255),
    ]);
  }

  // ═══════════════════════════════════════════════════════════════
  // MÉTODO GENÉRICO PARA TESTING MANUAL
  // ═══════════════════════════════════════════════════════════════

  /// Escribe bytes directamente a una característica BLE por UUID
  /// Método genérico para testing de comandos desconocidos
  ///
  /// [characteristicUuid] UUID de la característica (ej: "f793f4fa-b2d3-7aa0-e746-99ebd1ff0000")
  /// [bytes] Lista de bytes a enviar
  Future<bool> writeToCharacteristic(String characteristicUuid, List<int> bytes) async {
    try {
      final services = await device.discoverServices();

      // Buscar la característica en todos los servicios
      for (var service in services) {
        for (var characteristic in service.characteristics) {
          if (characteristic.uuid.toString().toLowerCase() == characteristicUuid.toLowerCase()) {
            await characteristic.write(bytes);

            developer.log(
              'Written to ${characteristicUuid.substring(0, 8)}: ${bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join('-')}',
              name: 'MonsterZoneController',
            );

            return true;
          }
        }
      }

      developer.log(
        'Characteristic not found: $characteristicUuid',
        name: 'MonsterZoneController',
      );
      return false;
    } catch (e) {
      developer.log(
        'Error writing to characteristic: $e',
        name: 'MonsterZoneController',
      );
      return false;
    }
  }

  /// Comandos de sistema capturados por Wireshark
  /// Confirmados por usuario con app oficial
  static const int systemCommand80 = 0x80; // Propósito: Por determinar
  static const int systemCommand81 = 0x81; // Modo Bluetooth
  static const int systemCommand82 = 0x82; // Modo AUX
  static const int systemCommand83 = 0x83; // 83 00 00: muestra la fuente actual en la pantalla (verificado)
  static const int systemCommand84 = 0x84; // Modo Radio FM
  static const int systemCommand85 = 0x85; // 85 00 00: cambia a Radio FM y pone el EQ en Flat (verificado)

  // ═══════════════════════════════════════════════════════════════
  // MODOS DE ENTRADA (CONFIRMADOS)
  // ═══════════════════════════════════════════════════════════════

  /// Cambia a modo Bluetooth
  /// Comando: 0x81
  Future<bool> setModeBluetooth() async {
    developer.log('Switching to Bluetooth mode', name: 'MonsterZoneController');
    return sendSystemCommand(BleUuids.modeBluetooth, 0xFB, 0xBE);
  }

  /// Cambia a modo AUX
  /// Comando: 0x82
  Future<bool> setModeAux() async {
    developer.log('Switching to AUX mode', name: 'MonsterZoneController');
    return sendSystemCommand(BleUuids.modeAux, 0xFC, 0xEC);
  }

  /// Cambia a modo Radio FM
  /// Comando: 0x84
  Future<bool> setModeRadio() async {
    developer.log('Switching to Radio FM mode', name: 'MonsterZoneController');
    return sendSystemCommand(BleUuids.modeRadio, 0x03, 0x6B);
  }

  // ═══════════════════════════════════════════════════════════════
  // ECUALIZADOR (EQ PRESETS)
  // ═══════════════════════════════════════════════════════════════

  /// Aplica un preset de ecualizador
  ///
  /// [preset] - Número del preset (0-5):
  /// - 0: Flat
  /// - 1: Jazz
  /// - 2: Rock
  /// - 3: Pop
  /// - 4: Classic
  /// - 5: Default
  ///
  /// Handle: 0x0034 (D2 EQ Write)
  /// Formato: 7 bytes [preset, 00, 00, 00, 00, 00, tono]
  /// [tone] cambia bass/treble; si se omite, se conserva [eqTone].
  Future<bool> setEqPreset(int preset, {int? tone}) async {
    if (preset < 0 || preset > 5) {
      developer.log(
        'Invalid EQ preset: $preset. Must be 0-5',
        name: 'MonsterZoneController',
      );
      return false;
    }

    try {
      final services = await device.discoverServices();
      final eqService = services.firstWhere(
        (s) =>
            s.uuid.toString().toLowerCase() ==
            BleUuids.monsterServiceD2.toLowerCase(),
        orElse: () =>
            throw Exception('EQ service (D2) not found'),
      );

      final eqChar = eqService.characteristics.firstWhere(
        (c) =>
            c.uuid.toString().toLowerCase() ==
            BleUuids.d2EqWriteChar.toLowerCase(),
        orElse: () =>
            throw Exception('EQ write characteristic not found'),
      );

      // Formato: [preset, 00, 00, 00, 00, 00, tono]
      final command = BleUuids.createEqCommand(preset, tone: tone ?? eqTone);
      await eqChar.write(command);
      // La bocina no notifica escrituras de la app: guardar el tono enviado
      eqTone = command[6];

      final presetNames = ['Flat', 'Jazz', 'Rock', 'Pop', 'Classic', 'Default'];
      developer.log(
        'EQ preset applied: ${presetNames[preset]}',
        name: 'MonsterZoneController',
      );

      return true;
    } catch (e) {
      developer.log(
        'Error setting EQ preset: $e',
        name: 'MonsterZoneController',
      );
      return false;
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // RADIO FM - CONTROL DE FRECUENCIA
  // ═══════════════════════════════════════════════════════════════

  /// Sintoniza una frecuencia FM específica
  ///
  /// [frequencyMHz] - Frecuencia en MHz (ej: 88.5, 90.0, 95.0)
  /// Rango válido: 87.5 - 108.0 FM
  /// Incremento: 0.1 MHz
  ///
  /// Ejemplo:
  /// ```dart
  /// await controller.setFmFrequency(88.5);  // Sintoniza 88.5 FM
  /// await controller.setFmFrequency(100.0); // Sintoniza 100.0 FM
  /// ```
  Future<bool> setFmFrequency(double frequencyMHz) async {
    try {
      final services = await device.discoverServices();
      final systemService = services.firstWhere(
        (s) =>
            s.uuid.toString().toLowerCase() ==
            BleUuids.monsterServiceD0.toLowerCase(),
        orElse: () =>
            throw Exception('System service (D0) not found'),
      );

      final systemChar = systemService.characteristics.firstWhere(
        (c) =>
            c.uuid.toString().toLowerCase() ==
            BleUuids.d0SystemWriteChar.toLowerCase(),
        orElse: () =>
            throw Exception('System write characteristic not found'),
      );

      final command = BleUuids.createFmTuneCommand(frequencyMHz);
      await systemChar.write(command);

      developer.log(
        'FM tuned to ${frequencyMHz.toStringAsFixed(1)} MHz',
        name: 'MonsterZoneController',
      );

      return true;
    } catch (e) {
      developer.log(
        'Error tuning FM frequency: $e',
        name: 'MonsterZoneController',
      );
      return false;
    }
  }

  /// Incrementa la frecuencia FM en 0.1 MHz
  ///
  /// Lee la frecuencia actual del estado del sistema y la incrementa
  Future<bool> fmFrequencyUp() async {
    try {
      final state = await getSystemState();
      if (state == null) {
        developer.log(
          'Cannot read system state for FM frequency',
          name: 'MonsterZoneController',
        );
        return false;
      }

      final currentByte = state['byte2'] as int;
      final newByte = (currentByte + 1).clamp(0x6B, 0xFF);

      if (newByte == currentByte) {
        developer.log(
          'FM frequency already at maximum (108.0 FM)',
          name: 'MonsterZoneController',
        );
        return false;
      }

      final newFreq = BleUuids.fmByteToFrequency(newByte);
      return await setFmFrequency(newFreq);
    } catch (e) {
      developer.log(
        'Error incrementing FM frequency: $e',
        name: 'MonsterZoneController',
      );
      return false;
    }
  }

  /// Decrementa la frecuencia FM en 0.1 MHz
  ///
  /// Lee la frecuencia actual del estado del sistema y la decrementa
  Future<bool> fmFrequencyDown() async {
    try {
      final state = await getSystemState();
      if (state == null) {
        developer.log(
          'Cannot read system state for FM frequency',
          name: 'MonsterZoneController',
        );
        return false;
      }

      final currentByte = state['byte2'] as int;
      final newByte = (currentByte - 1).clamp(0x6B, 0xFF);

      if (newByte == currentByte) {
        developer.log(
          'FM frequency already at minimum (87.5 FM)',
          name: 'MonsterZoneController',
        );
        return false;
      }

      final newFreq = BleUuids.fmByteToFrequency(newByte);
      return await setFmFrequency(newFreq);
    } catch (e) {
      developer.log(
        'Error decrementing FM frequency: $e',
        name: 'MonsterZoneController',
        );
      return false;
    }
  }

  /// Obtiene la frecuencia FM actual (si está en modo Radio)
  ///
  /// Retorna null si no está en modo Radio o si hay un error
  Future<double?> getCurrentFmFrequency() async {
    try {
      final state = await getSystemState();
      if (state == null) return null;

      // Verificar si está en modo Radio FM (byte0 = 0x84)
      if (state['byte0'] != 0x84) {
        developer.log(
          'Not in Radio FM mode (byte0 = 0x${state['byte0'].toRadixString(16)})',
          name: 'MonsterZoneController',
        );
        return null;
      }

      final freqByte = state['byte2'] as int;
      return BleUuids.fmByteToFrequency(freqByte);
    } catch (e) {
      developer.log(
        'Error getting current FM frequency: $e',
        name: 'MonsterZoneController',
      );
      return null;
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // CONTROL DE ENERGÍA Y SISTEMA
  // ═══════════════════════════════════════════════════════════════

  /// Enciende o apaga el dispositivo
  /// Comando: 0x80
  Future<bool> setPower() async {
    developer.log('Toggling power', name: 'MonsterZoneController');
    return sendSystemCommand(BleUuids.commandPower, 0xFA, 0xEA);
  }

  /// Pone el dispositivo en modo Standby
  /// Comando: 0x80 0xAE 0xBF 0x00
  /// Notificación esperada: 0x80 0xAE 0xBF 0x0A en handle 0x0027
  Future<bool> setStandby() async {
    developer.log('Setting device to standby', name: 'MonsterZoneController');
    return sendSystemCommand(0x80, 0xAE, 0xBF);
  }

  /// Enciende el dispositivo desde standby
  /// Comando confirmado: 0x80 0xFA 0xEA (Power ON)
  /// Notificación esperada: 0x82 0xFC 0xEC 0x0A (restaura última fuente)
  Future<bool> powerOn({String mode = 'bluetooth'}) async {
    developer.log('Powering on device with command 0x80 0xFA 0xEA', name: 'MonsterZoneController');

    // Usar el comando de power ON directamente (80 FA EA)
    // Este es el comando correcto según documentación
    return setPower();
  }

  /// Lee el estado actual del power (encendido/standby)
  /// Retorna true si está encendido, false si está en standby, null si hay error
  Future<bool?> readPowerState() async {
    try {
      final services = await device.discoverServices();
      final systemService = services.firstWhere(
        (s) => s.uuid.toString().toLowerCase() == BleUuids.monsterServiceD0.toLowerCase(),
        orElse: () => throw Exception('System service (D0) not found'),
      );

      final systemReadChar = systemService.characteristics.firstWhere(
        (c) => c.uuid.toString().toLowerCase() == BleUuids.d0SystemReadChar.toLowerCase(),
        orElse: () => throw Exception('System read characteristic not found'),
      );

      final value = await systemReadChar.read();

      if (value.isNotEmpty) {
        final isStandby = BleUuids.isStandbyNotification(value);
        final isPoweredOn = BleUuids.isPowerOnNotification(value);

        developer.log(
          'Power state read: ${value.map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ')} - ${isStandby ? "STANDBY" : isPoweredOn ? "POWER ON" : "UNKNOWN"}',
          name: 'MonsterZoneController',
        );

        if (isStandby) return false;
        if (isPoweredOn) return true;
      }

      return null;
    } catch (e) {
      developer.log('Error reading power state: $e', name: 'MonsterZoneController');
      return null;
    }
  }

  /// Suscribe a cambios en el estado del sistema
  /// Detecta automáticamente si el dispositivo está encendido o en standby
  /// basándose en las notificaciones del handle 0x0027
  Stream<Map<String, dynamic>> systemStateStream() {
    return _characteristicStream(
      BleUuids.monsterServiceD0,
      BleUuids.d0SystemReadChar,
    ).map((value) {
      if (value.length >= 3) {
        final isStandby = BleUuids.isStandbyNotification(value);
        final isPoweredOn = BleUuids.isPowerOnNotification(value);

        String mode = 'unknown';
        if (isStandby) {
          mode = 'standby';
        } else if (isPoweredOn) {
          // Determinar modo activo basado en el primer byte
          switch (value[0]) {
            case 0x81:
              mode = 'bluetooth';
              break;
            case 0x82:
              mode = 'aux';
              break;
            case 0x84:
              mode = 'fm';
              break;
            case 0x85:
              mode = 'unknown_active';
              break;
          }
        }

        return {
          'raw': value.map((b) => b.toRadixString(16).padLeft(2, '0')).join('-'),
          'isStandby': isStandby,
          'isPoweredOn': isPoweredOn,
          'mode': mode,
          'byte0': value[0],
          'byte1': value.length > 1 ? value[1] : 0,
          'byte2': value.length > 2 ? value[2] : 0,
          'byte3': value.length > 3 ? value[3] : 0,
        };
      }
      return {
        'raw': 'empty',
        'isStandby': false,
        'isPoweredOn': false,
        'mode': 'unknown'
      };
    });
  }

  // ═══════════════════════════════════════════════════════════════
  // INFORMACIÓN DEL DISPOSITIVO
  // ═══════════════════════════════════════════════════════════════

  /// Lee toda la información del dispositivo
  Future<Map<String, String>> getDeviceInfo() async {
    final info = <String, String>{};

    try {
      final services = await device.discoverServices();
      final deviceInfoService = services.firstWhere(
        (s) =>
            s.uuid.toString().toLowerCase() ==
            BleUuids.deviceInformation.toLowerCase(),
        orElse: () =>
            throw Exception('Device Information service not found'),
      );

      // Leer fabricante
      info['manufacturer'] = await _readStringCharacteristic(
            deviceInfoService,
            BleUuids.manufacturerNameChar,
          ) ??
          'Unknown';

      // Leer modelo
      info['model'] = await _readStringCharacteristic(
            deviceInfoService,
            BleUuids.modelNumberChar,
          ) ??
          'Unknown';

      // Leer firmware
      info['firmware'] = await _readStringCharacteristic(
            deviceInfoService,
            BleUuids.firmwareRevisionChar,
          ) ??
          'Unknown';

      // Leer hardware
      info['hardware'] = await _readStringCharacteristic(
            deviceInfoService,
            BleUuids.hardwareRevisionChar,
          ) ??
          'Unknown';

      // Leer software
      info['software'] = await _readStringCharacteristic(
            deviceInfoService,
            BleUuids.softwareRevisionChar,
          ) ??
          'Unknown';
    } catch (e) {
      developer.log(
        'Error reading device info: $e',
        name: 'MonsterZoneController',
      );
    }

    return info;
  }

  // ═══════════════════════════════════════════════════════════════
  // MÉTODOS AUXILIARES
  // ═══════════════════════════════════════════════════════════════

  /// Lee una característica y la convierte a String
  Future<String?> _readStringCharacteristic(
    BluetoothService service,
    String characteristicUuid,
  ) async {
    try {
      final char = service.characteristics.firstWhere(
        (c) =>
            c.uuid.toString().toLowerCase() ==
            characteristicUuid.toLowerCase(),
        orElse: () => throw Exception('Characteristic not found'),
      );

      final value = await char.read();
      return String.fromCharCodes(value);
    } catch (e) {
      return null;
    }
  }

  /// Crea un stream para una característica con NOTIFY
  Stream<List<int>> _characteristicStream(
    String serviceUuid,
    String characteristicUuid,
  ) async* {
    try {
      final services = await device.discoverServices();
      final service = services.firstWhere(
        (s) =>
            s.uuid.toString().toLowerCase() == serviceUuid.toLowerCase(),
        orElse: () =>
            throw Exception('Service $serviceUuid not found'),
      );

      final characteristic = service.characteristics.firstWhere(
        (c) =>
            c.uuid.toString().toLowerCase() ==
            characteristicUuid.toLowerCase(),
        orElse: () =>
            throw Exception('Characteristic $characteristicUuid not found'),
      );

      // Habilitar notificaciones
      await characteristic.setNotifyValue(true);

      // Emitir valores cuando lleguen
      await for (var value in characteristic.lastValueStream) {
        yield value;
      }
    } catch (e) {
      developer.log(
        'Error creating characteristic stream: $e',
        name: 'MonsterZoneController',
      );
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // SUSCRIPCIÓN A NOTIFICACIONES
  // ═══════════════════════════════════════════════════════════════

  /// Diagnóstico: características con NOTIFY cuyo uso no se conoce.
  /// Clave = nombre corto para los logs.
  static const Map<String, List<String>> diagnosticNotifyChars = {
    'D5 clock 0x0047': [BleUuids.monsterServiceD5, BleUuids.d5ClockReadChar],
    'D8 pass-through 0x0057': [BleUuids.monsterServiceD8, BleUuids.d8PassThroughReadChar],
  };

  /// Suscribe a una característica y emite los bytes crudos de cada aviso
  Stream<List<int>> subscribeToRawNotifications(
    String serviceUuid,
    String characteristicUuid,
  ) {
    return _characteristicStream(serviceUuid, characteristicUuid);
  }

  /// Suscribe a los avisos de alarmas (handle 0x004f).
  ///
  /// La bocina los envía al configurar alarmas con sus botones, con el mismo
  /// formato de 6 bytes que [setAlarms] (ver [Alarm.fromBytes]). La LECTURA de
  /// esta característica devuelve siempre `00 05 00 00 00 00`: solo sirven los avisos.
  Stream<List<int>> subscribeToAlarmNotifications() async* {
    await for (final value in _characteristicStream(
      BleUuids.monsterServiceD6,
      BleUuids.d6AlarmReadChar,
    )) {
      if (value.length >= 6) yield value;
    }
  }

  /// Suscribe a notificaciones de EQ (handle 0x0037)
  ///
  /// La bocina notifica cada cambio de preset, también desde sus botones.
  /// Formato (captura HCI): [preset, 00, 00, 00, 00, 00, tono]; ver
  /// [BleUuids.createEqCommand]. Actualiza [eqTone].
  Stream<int> subscribeToEqNotifications() async* {
    await for (final value in _characteristicStream(
      BleUuids.monsterServiceD2,
      BleUuids.d2EqReadChar,
    )) {
      onEqReport(value);
      if (value.isNotEmpty && value[0] <= 5) {
        developer.log('EQ changed: ${value[0]}', name: 'MonsterZoneController');
        yield value[0];
      }
    }
  }

  /// Suscribe a notificaciones de volumen (handle 0x002f)
  ///
  /// Retorna un Stream con el nivel de volumen (0-32) cada vez que cambia
  Stream<int> subscribeToVolumeNotifications() async* {
    try {
      final services = await device.discoverServices();
      final volumeService = services.firstWhere(
        (s) => s.uuid.toString().toLowerCase() == BleUuids.monsterServiceD1.toLowerCase(),
        orElse: () => throw Exception('Volume service (D1) not found'),
      );

      final volumeReadChar = volumeService.characteristics.firstWhere(
        (c) => c.uuid.toString().toLowerCase() == BleUuids.d1VolumeReadChar.toLowerCase(),
        orElse: () => throw Exception('Volume read characteristic not found'),
      );

      // Habilitar notificaciones
      await volumeReadChar.setNotifyValue(true);
      developer.log('Subscribed to volume notifications', name: 'MonsterZoneController');

      // Escuchar cambios
      await for (var value in volumeReadChar.lastValueStream) {
        if (value.isNotEmpty) {
          final volume = value[0]; // Byte 0 = nivel de volumen (0-32)
          developer.log('Volume changed: $volume', name: 'MonsterZoneController');
          yield volume;
        }
      }
    } catch (e) {
      developer.log('Error subscribing to volume notifications: $e', name: 'MonsterZoneController');
    }
  }

  /// Suscribe a notificaciones del sistema (Standby, FM, etc.) (handle 0x0027)
  ///
  /// Retorna un Stream con un mapa que contiene el tipo de notificación y sus datos
  Stream<Map<String, dynamic>> subscribeToSystemNotifications() async* {
    try {
      final services = await device.discoverServices();
      final systemService = services.firstWhere(
        (s) => s.uuid.toString().toLowerCase() == BleUuids.monsterServiceD0.toLowerCase(),
        orElse: () => throw Exception('System service (D0) not found'),
      );

      final systemReadChar = systemService.characteristics.firstWhere(
        (c) => c.uuid.toString().toLowerCase() == BleUuids.d0SystemReadChar.toLowerCase(),
        orElse: () => throw Exception('System read characteristic not found'),
      );

      // Habilitar notificaciones
      await systemReadChar.setNotifyValue(true);
      developer.log('Subscribed to system notifications', name: 'MonsterZoneController');

      // Escuchar cambios
      await for (var value in systemReadChar.lastValueStream) {
        if (value.length >= 3) {
          final hexValue = value.map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ');
          developer.log('System notification: $hexValue', name: 'MonsterZoneController');

          // Detectar Standby usando helper function
          if (BleUuids.isStandbyNotification(value)) {
            developer.log('Device entered Standby mode', name: 'MonsterZoneController');
            yield {
              'type': 'standby',
              'data': true,
            };
          }
          // IMPORTANTE: Detectar cambio de frecuencia FM ANTES de power_on
          // Patrón dual:
          //   - 87.5-108.0 MHz: 84 03 XX 0a (rango bajo)
          //   - 108.0-108.0 MHz: 84 04 XX 0a (rango alto)
          else if (value.length >= 4 && value[0] == 0x84 && (value[1] == 0x03 || value[1] == 0x04) && value[3] == 0x0A) {
            final frequency = BleUuids.parseFmNotification(value);
            if (frequency != null) {
              developer.log('FM frequency changed: ${frequency.toStringAsFixed(1)} FM (protocol: 0x${value[1].toRadixString(16)}, byte: 0x${value[2].toRadixString(16)})', name: 'MonsterZoneController');
              yield {
                'type': 'fm_frequency',
                'data': frequency,
              };
            }
          }
          // Detectar Power On (cualquier modo activo) usando helper function
          else if (BleUuids.isPowerOnNotification(value)) {
            String mode = 'unknown';
            switch (value[0]) {
              case 0x81:
                mode = 'bluetooth';
                break;
              case 0x82:
                mode = 'aux';
                break;
              case 0x84:
                mode = 'fm';
                break;
              case 0x85:
                mode = 'unknown_active';
                break;
            }
            developer.log('Device powered ON - mode: $mode', name: 'MonsterZoneController');
            yield {
              'type': 'power_on',
              'data': true,
              'mode': mode,
            };
          }
        }
      }
    } catch (e) {
      developer.log('Error subscribing to system notifications: $e', name: 'MonsterZoneController');
    }
  }

  /// Suscribe a notificaciones de luces RGB (handle 0x003f)
  ///
  /// Retorna un Stream con el estado RGB actual cada vez que cambia
  Stream<Map<String, int>> subscribeToRgbNotifications() async* {
    try {
      final services = await device.discoverServices();
      final lightService = services.firstWhere(
        (s) => s.uuid.toString().toLowerCase() == BleUuids.monsterServiceD3.toLowerCase(),
        orElse: () => throw Exception('Light service (D3) not found'),
      );

      final lightReadChar = lightService.characteristics.firstWhere(
        (c) => c.uuid.toString().toLowerCase() == BleUuids.d3LightReadChar.toLowerCase(),
        orElse: () => throw Exception('Light read characteristic not found'),
      );

      // Habilitar notificaciones
      await lightReadChar.setNotifyValue(true);
      developer.log('Subscribed to RGB notifications', name: 'MonsterZoneController');

      // Escuchar cambios
      await for (var value in lightReadChar.lastValueStream) {
        if (value.length >= 7) {
          final w = value[0];
          final r = value[1];
          final g = value[2];
          final b = value[3];
          final mode = value[5];
          final brightness = value[6];

          developer.log(
            'RGB changed: W=$w R=$r G=$g B=$b Mode=$mode Brightness=$brightness',
            name: 'MonsterZoneController',
          );

          yield {
            'w': w,
            'r': r,
            'g': g,
            'b': b,
            'mode': mode,
            'brightness': brightness,
          };
        }
      }
    } catch (e) {
      developer.log('Error subscribing to RGB notifications: $e', name: 'MonsterZoneController');
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // ALARMAS
  // ═══════════════════════════════════════════════════════════════

  /// Sincroniza la hora actual con la bocina
  /// Formato: [YY][(DayOfWeek<<4)|Month][DD][HH][mm][SS]
  /// Handle: 0x0044 (D5 Clock Set Write)
  ///
  /// IMPORTANTE: Byte 1 contiene el mes en el nibble bajo (bits 0-3)
  /// y el día de la semana en el nibble alto (bits 4-7)
  /// [use24h] cambia la pantalla de la bocina a formato 24 h (bit 7 de la
  /// hora); sin él la bocina vuelve a 12 h. Ver [BleUuids.createClockCommand].
  Future<bool> syncTime({bool use24h = false}) async {
    try {
      final now = DateTime.now();
      final command = BleUuids.createClockCommand(now, use24h: use24h);

      developer.log('Syncing time: ${now.toString()}', name: 'MonsterZoneController');
      developer.log('Time command: ${command.map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ')}', name: 'MonsterZoneController');

      final services = await device.discoverServices();
      developer.log('Services discovered: ${services.length}', name: 'MonsterZoneController');

      // Listar todos los servicios para debug
      for (var service in services) {
        developer.log('  Service: ${service.uuid}', name: 'MonsterZoneController');
      }

      final clockService = services.firstWhere(
        (s) =>
            s.uuid.toString().toLowerCase() ==
            BleUuids.monsterServiceD5.toLowerCase(),
        orElse: () => throw Exception('Clock service (D5) not found'),
      );
      developer.log('Clock service found: ${clockService.uuid}', name: 'MonsterZoneController');

      // Listar características del servicio D5
      for (var char in clockService.characteristics) {
        developer.log('  Characteristic: ${char.uuid}, properties: ${char.properties}', name: 'MonsterZoneController');
      }

      final clockChar = clockService.characteristics.firstWhere(
        (c) =>
            c.uuid.toString().toLowerCase() ==
            BleUuids.d5ClockWriteChar.toLowerCase(),
        orElse: () =>
            throw Exception('Clock write characteristic not found'),
      );
      developer.log('Clock characteristic found: ${clockChar.uuid}', name: 'MonsterZoneController');

      // IMPORTANTE: El APK usa Write Command (Opcode 0x52) sin respuesta
      await clockChar.write(command, withoutResponse: true);
      developer.log('Time synced successfully via D5 service', name: 'MonsterZoneController');
      return true;
    } catch (e) {
      developer.log('Error syncing time: $e', name: 'MonsterZoneController');
      return false;
    }
  }

  /// Configura las alarmas en la bocina
  /// IMPORTANTE: El protocolo requiere enviar AMBAS alarmas en cada comando
  /// [slot1] modelo de alarma para Slot 1 (null = slot vacío)
  /// [slot2] modelo de alarma para Slot 2 (null = slot vacío)
  ///
  /// Formato del comando (6 bytes):
  /// [Byte0] [Byte1] [Byte2] [Byte3] [Byte4] [Byte5]
  /// Estado  Hora2   Min2    Hora1   Min1    Repeat/Sleep
  ///
  /// Handle: 0x004c (D6 Alarm Clock Set Write)
  Future<bool> setAlarms({Alarm? slot1, Alarm? slot2}) async {
    try {
      final command = Alarm.toBytes(slot1: slot1, slot2: slot2);

      developer.log(
        'Setting alarms - Slot1: ${slot1?.formattedTime ?? "empty"} ${slot1?.enabled ?? false ? "ON" : "OFF"}, Slot2: ${slot2?.formattedTime ?? "empty"} ${slot2?.enabled ?? false ? "ON" : "OFF"}',
        name: 'MonsterZoneController',
      );
      developer.log(
        'Alarm command: ${command.map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ')}',
        name: 'MonsterZoneController',
      );

      final services = await device.discoverServices();
      final alarmService = services.firstWhere(
        (s) =>
            s.uuid.toString().toLowerCase() ==
            BleUuids.monsterServiceD6.toLowerCase(),
        orElse: () => throw Exception('Alarm service (D6) not found'),
      );

      final alarmChar = alarmService.characteristics.firstWhere(
        (c) =>
            c.uuid.toString().toLowerCase() ==
            BleUuids.d6AlarmWriteChar.toLowerCase(),
        orElse: () =>
            throw Exception('Alarm write characteristic not found'),
      );

      // Con respuesta: si la bocina rechaza el valor, devuelve un error ATT
      await alarmChar.write(command);
      developer.log(
        'Alarms configured successfully via D6 service',
        name: 'MonsterZoneController',
      );
      return true;
    } catch (e) {
      developer.log(
        'Error setting alarms: $e',
        name: 'MonsterZoneController',
      );
      return false;
    }
  }
}
