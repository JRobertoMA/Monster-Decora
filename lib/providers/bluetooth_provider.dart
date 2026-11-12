import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/monster_device.dart';
import '../models/fm_preset.dart';
import '../models/alarm.dart';
import '../models/light_preset.dart';
import '../services/bluetooth_service.dart';
import '../services/monster_zone_controller.dart';
import '../services/fm_presets_service.dart';
import '../services/ble_uuids.dart';
import '../services/device_state.dart';

class BluetoothProvider extends ChangeNotifier {
  final BluetoothService _bluetoothService = BluetoothService();
  final FmPresetsService _fmPresetsService = FmPresetsService();

  List<MonsterDevice> _devices = [];
  MonsterDevice? _connectedDevice;
  MonsterZoneController? _controller;
  bool _isScanning = false;
  bool _isBluetoothOn = false;
  bool _isConnecting = false;
  String _connectionStatus = '';

  // Estado de Radio FM
  double _currentFmFrequency = 87.5;
  List<FmPreset> _fmPresets = [];

  // Estado de Ecualizador
  int _currentEqPreset = 0; // 0-5 (0=Flat, 1=Jazz, 2=Rock, 3=Pop, 4=Classic, 5=Default)

  // Estado de luces RGB
  int _ledBrightness = 100; // 0-100
  // Valores RGB guardados en formato Monster (0-100) - estos son los valores ESCALADOS por el brillo
  int _lastR = 0;
  int _lastG = 0;
  int _lastB = 0;
  int _lastW = 0;
  // Valores RGB BASE al 100% (antes de aplicar brillo) en formato Monster (0-100)
  int _baseR = 0;
  int _baseG = 0;
  int _baseB = 0;
  int _baseW = 0;
  bool _isCycleMode = false; // Estado del modo Cycle Color
  int _lightPreset = LightPreset.off; // 0 apagado, 1–8 preset "C-n", 9 color libre
  String? _lightReportedKey; // último estado de luces INFORMADO por la bocina

  // Estado de Alarmas
  Alarm? _alarm1;
  Alarm? _alarm2;
  Timer? _alarmExpiryTimer;

  List<MonsterDevice> get devices => _devices;
  MonsterDevice? get connectedDevice => _connectedDevice;
  MonsterZoneController? get controller => _controller;
  bool get isScanning => _isScanning;
  bool get isBluetoothOn => _isBluetoothOn;
  bool get isConnecting => _isConnecting;
  String get connectionStatus => _connectionStatus;

  // Getters de Radio FM
  double get currentFmFrequency => _currentFmFrequency;
  List<FmPreset> get fmPresets => _fmPresets;

  // Getters de Ecualizador
  int get currentEqPreset => _currentEqPreset;

  // Getters de LEDs
  int get ledBrightness => _ledBrightness;
  bool get isCycleMode => _isCycleMode;

  /// Preset de luz activo: 0 apagado, 1–8 = "C-n" de la bocina, 9 = color libre
  int get lightPreset => _lightPreset;

  /// Tono (0–360°) del color activo para marcarlo en la rueda; null si las
  /// luces están apagadas o el color no tiene tono (ciclo, blanco)
  double? get activeLightHue {
    if (_lightPreset == LightPreset.off || _lightPreset == LightPreset.cycle) return null;
    return LightPreset.hueOf(_baseR, _baseG, _baseB);
  }

  /// Color activo para mostrarlo (null si apagadas)
  Color? get activeLightColor {
    if (_lightPreset == LightPreset.off) return null;
    final preset = LightPreset.byNumber(_lightPreset);
    if (preset != null && _lightPreset != LightPreset.cycle) return preset.color;
    if (_lightPreset == LightPreset.cycle) return LightPreset.byNumber(1)!.color;
    return Color.fromARGB(255, (_baseR * 255 / 100).round(), (_baseG * 255 / 100).round(), (_baseB * 255 / 100).round());
  }

  // Getters de Alarmas
  Alarm? get alarm1 => _alarm1;
  Alarm? get alarm2 => _alarm2;

  BluetoothProvider() {
    _init();
  }

  Future<void> _init() async {
    _isBluetoothOn = await _bluetoothService.checkBluetoothState();

    // Cargar presets de FM
    _fmPresets = await _fmPresetsService.loadPresets();

    // Cargar alarmas guardadas
    await _loadSavedAlarms();
    await _expireFiredAlarms();
    _alarmExpiryTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _expireFiredAlarms(),
    );
    await _loadClockFormat();

    notifyListeners();

    _bluetoothService.devicesStream.listen((devices) {
      _devices = devices;
      notifyListeners();
    });

    // Intentar reconexión automática al último dispositivo
    await _attemptAutoReconnect();
  }

  /// Guarda el MAC address del último dispositivo conectado
  Future<void> _saveLastConnectedDevice(String macAddress) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('last_connected_device', macAddress);
    } catch (e) {
      debugPrint('Error saving last connected device: $e');
    }
  }

  /// Obtiene el MAC address del último dispositivo conectado
  Future<String?> _getLastConnectedDevice() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString('last_connected_device');
    } catch (e) {
      debugPrint('Error getting last connected device: $e');
      return null;
    }
  }

  /// Carga las alarmas guardadas desde SharedPreferences
  Future<void> _loadSavedAlarms() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Cargar Alarm 1
      final alarm1Json = prefs.getString('alarm_slot_1');
      if (alarm1Json != null) {
        final Map<String, dynamic> alarm1Map =
            Map<String, dynamic>.from(Uri.splitQueryString(alarm1Json).map(
          (key, value) => MapEntry(key, _parseValue(value)),
        ));
        _alarm1 = Alarm.fromJson(alarm1Map);
        debugPrint('Loaded Alarm 1: ${_alarm1.toString()}');
      }

      // Cargar Alarm 2
      final alarm2Json = prefs.getString('alarm_slot_2');
      if (alarm2Json != null) {
        final Map<String, dynamic> alarm2Map =
            Map<String, dynamic>.from(Uri.splitQueryString(alarm2Json).map(
          (key, value) => MapEntry(key, _parseValue(value)),
        ));
        _alarm2 = Alarm.fromJson(alarm2Map);
        debugPrint('Loaded Alarm 2: ${_alarm2.toString()}');
      }
    } catch (e) {
      debugPrint('Error loading saved alarms: $e');
    }
  }

  /// Aplica el aviso de alarmas de la bocina (ambos slots, ver [Alarm.fromBytes])
  Future<void> _applyAlarmReport(List<int> bytes) async {
    final report = Alarm.fromBytes(bytes);
    if (report == null) return;
    debugPrint('Alarm report from speaker: '
        '${bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ')}');

    var changed = false;
    for (final incoming in [report.slot1, report.slot2]) {
      final current = incoming.slot == 1 ? _alarm1 : _alarm2;
      // Sin cambios: conservar la alarma local (y su armedAt)
      if (current != null && _sameAlarm(current, incoming)) continue;
      // Slot vacío: desactivado con la hora de marcador que envía la app
      if (current == null &&
          !incoming.enabled &&
          incoming.time == Alarm.placeholderTime(incoming.slot)) {
        continue;
      }
      if (incoming.slot == 1) {
        _alarm1 = incoming;
      } else {
        _alarm2 = incoming;
      }
      await _saveAlarm(incoming);
      changed = true;
    }
    if (changed) notifyListeners();
  }

  bool _sameAlarm(Alarm a, Alarm b) =>
      a.time == b.time &&
      a.repeat == b.repeat &&
      a.sound == b.sound &&
      a.enabled == b.enabled;

  /// Desactiva en la app las alarmas "Once" que ya sonaron. La bocina las
  /// desactiva sola después de sonar, pero no lo avisa por Bluetooth.
  Future<void> _expireFiredAlarms() async {
    final now = DateTime.now();
    var changed = false;
    for (final alarm in [_alarm1, _alarm2]) {
      if (alarm == null || !alarm.hasFired(now)) continue;
      final expired = alarm.copyWith(enabled: false);
      if (alarm.slot == 1) {
        _alarm1 = expired;
      } else {
        _alarm2 = expired;
      }
      await _saveAlarm(expired);
      debugPrint('Alarm ${alarm.slot} (Once) already fired: marked as disabled');
      changed = true;
    }
    if (changed) notifyListeners();
  }

  /// Convierte un string a su tipo correcto (int o bool)
  dynamic _parseValue(String value) {
    if (value == 'true') return true;
    if (value == 'false') return false;
    final intValue = int.tryParse(value);
    if (intValue != null) return intValue;
    return value;
  }

  /// Guarda una alarma en SharedPreferences
  Future<void> _saveAlarm(Alarm alarm) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final json = alarm.toJson();

      // Convertir Map a query string para almacenamiento simple
      final queryString = json.entries.map((e) => '${e.key}=${e.value}').join('&');

      await prefs.setString('alarm_slot_${alarm.slot}', queryString);
      debugPrint('Saved Alarm ${alarm.slot}: $queryString');
    } catch (e) {
      debugPrint('Error saving alarm: $e');
    }
  }

  /// Intenta reconectar automáticamente al último dispositivo conectado
  Future<void> _attemptAutoReconnect() async {
    final lastDeviceMac = await _getLastConnectedDevice();
    if (lastDeviceMac == null) {
      debugPrint('No previous device to reconnect');
      return;
    }

    debugPrint('Attempting auto-reconnect to: $lastDeviceMac');
    _connectionStatus = 'Searching for device...';
    notifyListeners();
    
    // Asegurarse de que el adaptador esté encendido antes de escanear
    if (!await _bluetoothService.checkBluetoothState()) {
      debugPrint('Bluetooth is off, skipping auto-reconnect');
      return;
    }

    // Iniciar escaneo para encontrar el dispositivo
    await startScan();

    // Esperar hasta 10 segundos para encontrar el dispositivo
    for (int i = 0; i < 20; i++) {
      await Future.delayed(const Duration(milliseconds: 500));

      // Buscar el dispositivo en la lista de dispositivos descubiertos
      final device = _devices.where((d) => d.id == lastDeviceMac).firstOrNull;
      if (device != null) {
        debugPrint('Found last device, attempting connection...');
        await stopScan();

        // Pequeño delay antes de conectar para evitar error 133
        await Future.delayed(const Duration(milliseconds: 500));

        // Intentar conectar hasta 3 veces si falla
        bool success = false;
        for (int attempt = 1; attempt <= 3 && !success; attempt++) {
          // Verificar si el widget/provider no ha sido descartado
          if (!hasListeners) return; 
          
          debugPrint('Connection attempt $attempt/3');
          _connectionStatus = 'Connecting... (attempt $attempt/3)';
          notifyListeners();

          success = await connectToDevice(device);

          if (!success && attempt < 3) {
            // Esperar antes del siguiente intento
            await Future.delayed(Duration(seconds: attempt));
          }
        }

        if (success) {
          debugPrint('Auto-reconnect successful!');
          _connectionStatus = 'Connected';
        } else {
          debugPrint('Auto-reconnect failed after 3 attempts');
          _connectionStatus = 'Failed to connect after 3 attempts';
        }
        notifyListeners();
        return;
      }
    }

    // No se encontró el dispositivo después de 10 segundos
    debugPrint('Last device not found after timeout');
    await stopScan();
  }

  Future<void> startScan() async {
    _isScanning = true;
    notifyListeners();

    await _bluetoothService.startScan();

    // Automatically stop scanning after timeout
    Future.delayed(const Duration(seconds: 15), () {
      if (_isScanning) {
        stopScan();
      }
    });
  }

  Future<void> stopScan() async {
    await _bluetoothService.stopScan();
    _isScanning = false;
    notifyListeners();
  }

  Future<bool> connectToDevice(MonsterDevice device) async {
    _isConnecting = true;
    _connectionStatus = 'Connecting to ${device.name}...';
    notifyListeners();

    final success = await _bluetoothService.connectToDevice(device);
    if (success) {
      _connectedDevice = device;
      _controller = MonsterZoneController(device.device);

      _connectionStatus = 'Initializing...';
      notifyListeners();

      // Guardar el dispositivo como último conectado
      await _saveLastConnectedDevice(device.id);

      // Leer volumen inicial
      final currentVolume = await _controller!.getVolume();
      if (currentVolume != null) {
        _connectedDevice!.volume = currentVolume;
      }

      // Leer preset de EQ actual
      final currentEq = await _controller!.getEqualizer();
      if (currentEq != null) {
        _currentEqPreset = currentEq;
      }
      await _restoreEqTone(device.id);

      // Leer el estado de las luces (preset "C-n" activo, color y brillo)
      final light = await _controller!.getLightState();
      if (light != null) {
        _applyLightState(light, notify: false);
        await _restoreLightState(device.id);
      }

      // Leer estado inicial del power (standby/on)
      final powerState = await _controller!.readPowerState();
      if (powerState != null) {
        _connectedDevice!.isPowerOn = powerState;
        debugPrint('Initial power state: ${powerState ? "ON" : "STANDBY"}');
      }

      // Suscribirse a notificaciones
      _subscribeToNotifications();

      _isConnecting = false;
      _connectionStatus = 'Connected';
      notifyListeners();
    } else {
      _isConnecting = false;
      _connectionStatus = 'Connection failed';
      notifyListeners();
    }
    return success;
  }

  /// Suscribe a todas las notificaciones BLE
  void _subscribeToNotifications() {
    if (_controller == null) return;

    // Suscribirse a notificaciones de volumen
    _controller!.subscribeToVolumeNotifications().listen((volume) {
      if (_connectedDevice != null) {
        _connectedDevice!.volume = volume;
        notifyListeners();
      }
    });

    // Suscribirse a notificaciones de EQ (también cambia desde los botones de la bocina)
    _controller!.subscribeToEqNotifications().listen((preset) {
      _currentEqPreset = preset;
      notifyListeners();
    });

    // Suscribirse a notificaciones del sistema (FM, Standby, Power)
    _controller!.subscribeToSystemNotifications().listen((notification) {
      final type = notification['type'] as String;
      final data = notification['data'];
      debugPrint('System notification: $type ($data), power before: ${_connectedDevice?.isPowerOn}');

      if (type == 'fm_frequency') {
        _currentFmFrequency = data as double;
        // El aviso de FM (84 03 XX 0a) también llega al encenderse la bocina
        // en FM (por ejemplo, por una alarma): FM activo = encendida
        if (_connectedDevice != null) {
          _connectedDevice!.isPowerOn = true;
        }
        notifyListeners();
      } else if (type == 'standby') {
        // Dispositivo entró en standby
        if (_connectedDevice != null) {
          _connectedDevice!.isPowerOn = false;
        }
        notifyListeners();
      } else if (type == 'power_on') {
        // Dispositivo se encendió
        if (_connectedDevice != null) {
          _connectedDevice!.isPowerOn = true;
        }
        notifyListeners();
      }
    });

    // Diagnóstico (solo debug): avisos de reloj, alarmas y D8 en logcat,
    // y en la captura HCI (sin suscripción la bocina no los envía)
    if (kDebugMode) {
      MonsterZoneController.diagnosticNotifyChars.forEach((name, uuids) {
        _controller!.subscribeToRawNotifications(uuids[0], uuids[1]).listen((value) {
          final hex = value.map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ');
          debugPrint('[$name] notify: $hex');
        });
      });
    }

    // Avisos de alarmas: la bocina los envía al configurarlas con sus botones
    _controller!.subscribeToAlarmNotifications().listen(_applyAlarmReport);

    // Suscribirse a notificaciones de RGB
    _controller!.subscribeToRgbNotifications().listen(
      (state) => _applyLightState(state, fromNotification: true),
    );
  }

  /// Aplica un estado de luces leído o avisado por la bocina:
  /// {w, r, g, b (0–100), mode = preset "C-n" (0 apagado, 9 libre), brightness}
  void _applyLightState(
    Map<String, int> rgbState, {
    bool notify = true,
    bool fromNotification = false,
  }) {
    final key = [
      rgbState['w'], rgbState['r'], rgbState['g'], rgbState['b'],
      rgbState['mode'], rgbState['brightness'],
    ].join(',');
    // Al suscribirse, flutter_blue_plus reemite el último valor leído: no es
    // un cambio en la bocina y pisaría el estado restaurado al conectar
    if (fromNotification && key == _lightReportedKey) return;
    _lightReportedKey = key;

    // Actualizar el brillo si cambió desde el botón físico
    _ledBrightness = rgbState['brightness']!;

    // Byte 5 = preset ("C-n" en la pantalla de la bocina): 1 = ciclo de
    // colores, 2 = rojo, 3 = azul…, 9 = color libre de la app, 0 = apagado
    _isCycleMode = rgbState['mode'] == LightPreset.cycle;
    _lightPreset = rgbState['mode']!;

    // Actualizar último color (ya vienen en formato Monster 0-100)
    _lastR = rgbState['r']!;
    _lastG = rgbState['g']!;
    _lastB = rgbState['b']!;
    _lastW = rgbState['w']!;

    // Si el brillo es 100, el color actual ES el color base
    if (_ledBrightness == 100) {
      _baseR = _lastR;
      _baseG = _lastG;
      _baseB = _lastB;
      _baseW = _lastW;
    }

    if (notify) notifyListeners();
  }

  Future<void> disconnectDevice() async {
    if (_connectedDevice != null) {
      await _bluetoothService.disconnectDevice(_connectedDevice!);
      _connectedDevice = null;
      _controller = null;
      notifyListeners();
    }
  }

  /// Establece el volumen (0-32)
  Future<void> setVolume(int volume) async {
    if (_connectedDevice != null && _controller != null) {
      final success = await _controller!.setVolume(volume);
      if (success) {
        _connectedDevice!.volume = volume;
        notifyListeners();
      }
    }
  }

  /// Actualiza el volumen solo visualmente sin enviar comando BLE
  /// Usado por el slider durante el arrastre
  void updateVolumeVisual(int volume) {
    if (_connectedDevice != null) {
      _connectedDevice!.volume = volume;
      notifyListeners();
    }
  }

  /// Establece el volumen usando porcentaje (0-100)
  Future<void> setVolumePercent(int percent) async {
    final volume = MonsterZoneController.percentToVolume(percent);
    await setVolume(volume);
  }

  /// Obtiene el volumen como porcentaje (0-100)
  int get volumePercent {
    if (_connectedDevice != null) {
      return MonsterZoneController.volumeToPercent(_connectedDevice!.volume);
    }
    return 0;
  }

  /// Establece el preset del ecualizador
  /// 0: Flat (EQ-1), 1: Jazz (EQ-2), 2: Rock (EQ-3)
  /// 3: Pop (EQ-4), 4: Classic (EQ-5), 5: Default (EQ-6)
  Future<void> setEqualizer(int preset) async {
    if (_controller != null) {
      await _controller!.setEqualizer(preset);
      notifyListeners();
    }
  }

  /// Lee el preset actual del ecualizador
  Future<int?> getEqualizer() async {
    if (_controller != null) {
      return await _controller!.getEqualizer();
    }
    return null;
  }

  // ═══════════════════════════════════════════════════════════════
  // CONTROL DE LUCES LED
  // ═══════════════════════════════════════════════════════════════

  Future<void> setLightMode({
    required int mode,
    int brightness = 255,
    int red = 255,
    int green = 255,
    int blue = 255,
  }) async {
    if (_controller != null) {
      await _controller!.setLightMode(
        mode: mode,
        brightness: brightness,
        red: red,
        green: green,
        blue: blue,
      );
      notifyListeners();
    }
  }

  Future<void> lightsOff() async {
    if (_controller != null) {
      await _controller!.lightsOff();
      notifyListeners();
    }
  }

  Future<void> setLightColor({
    required int red,
    required int green,
    required int blue,
    int brightness = 255,
  }) async {
    if (_controller != null) {
      await _controller!.setLightColor(
        red: red,
        green: green,
        blue: blue,
        brightness: brightness,
      );
      notifyListeners();
    }
  }

  Future<Map<String, int>?> getLightState() async {
    if (_controller != null) {
      return await _controller!.getLightState();
    }
    return null;
  }

  /// Establece un preset de color RGB (1-8)
  /// 1: Ruleta/Cycle, 2: Rojo, 3: Azul, 4: Verde, 5: Magenta, 6: Amarillo, 7: Cyan, 8: Rosa/Blanco
  Future<void> setColorPreset(int preset) async {
    if (_controller != null) {
      await _controller!.setColorPreset(preset);

      // Los presets usan brillo 100 (0x64 en escala 0-100)
      _ledBrightness = 100;

      // Actualizar estado de cycle mode
      _isCycleMode = (preset == 1);
      _lightPreset = preset;

      // Guardar el color BASE y aplicado según el preset (valores en formato Monster 0-100)
      switch (preset) {
        case 1: // Ruleta/Cycle - empieza en rojo
          _baseR = 100; _baseG = 0; _baseB = 0; _baseW = 0;
          _lastR = 100; _lastG = 0; _lastB = 0; _lastW = 0;
          break;
        case 2: // Rojo
          _baseR = 100; _baseG = 0; _baseB = 0; _baseW = 0;
          _lastR = 100; _lastG = 0; _lastB = 0; _lastW = 0;
          break;
        case 3: // Azul
          _baseR = 0; _baseG = 0; _baseB = 100; _baseW = 0;
          _lastR = 0; _lastG = 0; _lastB = 100; _lastW = 0;
          break;
        case 4: // Verde
          _baseR = 0; _baseG = 100; _baseB = 0; _baseW = 0;
          _lastR = 0; _lastG = 100; _lastB = 0; _lastW = 0;
          break;
        case 5: // Morado (manual: C-5 Purple); la bocina informa R+B
          _baseR = 100; _baseG = 0; _baseB = 100; _baseW = 0;
          _lastR = 100; _lastG = 0; _lastB = 100; _lastW = 0;
          break;
        case 6: // Amarillo (manual: C-6 Yellow)
          _baseR = 100; _baseG = 100; _baseB = 0; _baseW = 0;
          _lastR = 100; _lastG = 100; _lastB = 0; _lastW = 0;
          break;
        case 7: // Turquesa (manual: C-7 Turquoise); la bocina informa G+B
          _baseR = 0; _baseG = 100; _baseB = 100; _baseW = 0;
          _lastR = 0; _lastG = 100; _lastB = 100; _lastW = 0;
          break;
        case 8: // Blanco (manual: C-8 White)
          _baseR = 100; _baseG = 100; _baseB = 100; _baseW = 100;
          _lastR = 100; _lastG = 100; _lastB = 100; _lastW = 100;
          break;
      }

      await _saveWrittenLightState();
      notifyListeners();
    }
  }

  /// Apaga las luces RGB
  Future<void> setLightsOff() async {
    if (_controller != null) {
      await _controller!.setLightsOff();
      // Resetear último color, brillo y color base
      _lastR = 0; _lastG = 0; _lastB = 0; _lastW = 0;
      _baseR = 0; _baseG = 0; _baseB = 0; _baseW = 0;
      _ledBrightness = 0; // Actualizar brillo a 0 cuando se apagan las luces
      _isCycleMode = false; // Desactivar cycle mode al apagar luces
      _lightPreset = LightPreset.off;
      await _saveWrittenLightState();
      notifyListeners();
    }
  }

  /// Establece un color RGB personalizado
  /// Los valores de entrada r,g,b deben estar en rango 0-255 (estándar)
  /// El slider de brillo escalará estos valores directamente
  Future<void> setRgbColor(int r, int g, int b, {int? brightness, int w = 0}) async {
    if (_controller != null) {
      // Convertir valores de entrada (0-255) a formato Monster (0-100) y guardar como color BASE
      _baseR = ((r / 255) * 100).round().clamp(0, 100);
      _baseG = ((g / 255) * 100).round().clamp(0, 100);
      _baseB = ((b / 255) * 100).round().clamp(0, 100);
      _baseW = ((w / 255) * 100).round().clamp(0, 100);

      // Si las luces están apagadas (brillo=0), encenderlas al 100% automáticamente
      if (_ledBrightness == 0) {
        _ledBrightness = 100;
      }

      // Aplicar el brillo actual del slider escalando el color base
      final brightnessPercent = _ledBrightness / 100.0;
      _lastR = (_baseR * brightnessPercent).round().clamp(0, 100);
      _lastG = (_baseG * brightnessPercent).round().clamp(0, 100);
      _lastB = (_baseB * brightnessPercent).round().clamp(0, 100);
      _lastW = (_baseW * brightnessPercent).round().clamp(0, 100);

      // Desactivar cycle mode al aplicar color personalizado
      _isCycleMode = false;
      _lightPreset = LightPreset.custom;

      // Enviar con brightness=100 fijo (el brillo ya está aplicado en los valores RGB)
      await _controller!.setRgbColorMonster(
        r: _lastR,
        g: _lastG,
        b: _lastB,
        w: _lastW,
        brightness: 100, // Siempre 100 porque el brillo ya está en los valores RGB
      );
      await _saveWrittenLightState();
      notifyListeners();
    }
  }

  /// Establece el brillo de los LEDs (0-100) escalando el color base
  Future<void> setLedBrightness(int brightness) async {
    _ledBrightness = brightness.clamp(0, 100);

    if (_controller != null) {
      // Si hay un color base guardado, escalar por el nuevo brillo
      // Cambiar el brillo envía un color libre (byte 5 = 9)
      _lightPreset = brightness > 0 ? LightPreset.custom : LightPreset.off;
      _isCycleMode = false;
      if (_baseR > 0 || _baseG > 0 || _baseB > 0 || _baseW > 0) {
        // Escalar el color base por el porcentaje de brillo
        final brightnessPercent = brightness / 100.0;
        _lastR = (_baseR * brightnessPercent).round().clamp(0, 100);
        _lastG = (_baseG * brightnessPercent).round().clamp(0, 100);
        _lastB = (_baseB * brightnessPercent).round().clamp(0, 100);
        _lastW = (_baseW * brightnessPercent).round().clamp(0, 100);

        // Enviar con brightness=100 fijo (el brillo ya está en los valores RGB)
        await _controller!.setRgbColorMonster(
          r: _lastR,
          g: _lastG,
          b: _lastB,
          w: _lastW,
          brightness: 100, // Siempre 100 porque el brillo ya está en los valores RGB
        );
      } else {
        // Si no hay color previo, usar blanco escalado por el brillo
        _baseW = 100;
        _lastW = brightness;
        await _controller!.setRgbColorMonster(
          r: 0,
          g: 0,
          b: 0,
          w: brightness,
          brightness: 100,
        );
      }
    }

    await _saveWrittenLightState();
    notifyListeners();
  }

  /// Guarda el estado de luces que escribió la app junto con lo que informaba
  /// la bocina en ese momento (ver [resolveDeviceState])
  Future<void> _saveWrittenLightState() async {
    if (_connectedDevice == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final id = _connectedDevice!.id;
      await prefs.setString('light_written_$id', [
        _lightPreset, _ledBrightness,
        _lastW, _lastR, _lastG, _lastB,
        _baseW, _baseR, _baseG, _baseB,
      ].join(','));
      await prefs.setString('light_reported_$id', _lightReportedKey ?? '');
    } catch (e) {
      debugPrint('Error saving light state: $e');
    }
  }

  /// Al conectar: usa el estado de luces que escribió la app si la bocina no
  /// lo cambió con sus botones desde entonces
  Future<void> _restoreLightState(String deviceId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final written = prefs.getString('light_written_$deviceId');
      final reported = _lightReportedKey ?? '';
      final chosen = resolveDeviceState<String>(
        reported: reported,
        savedWritten: written,
        savedReported: prefs.getString('light_reported_$deviceId'),
      );
      if (written == null || chosen != written) return;
      final v = written.split(',').map(int.parse).toList();
      if (v.length != 10) return;
      _lightPreset = v[0];
      _ledBrightness = v[1];
      _lastW = v[2]; _lastR = v[3]; _lastG = v[4]; _lastB = v[5];
      _baseW = v[6]; _baseR = v[7]; _baseG = v[8]; _baseB = v[9];
      _isCycleMode = _lightPreset == LightPreset.cycle;
    } catch (e) {
      debugPrint('Error restoring light state: $e');
    }
  }

  /// Actualiza el brillo LED solo visualmente sin enviar comando BLE
  /// Usado por el slider durante el arrastre
  void updateLedBrightnessVisual(int brightness) {
    _ledBrightness = brightness.clamp(0, 100);
    notifyListeners();
  }

  // ═══════════════════════════════════════════════════════════════
  // SISTEMA Y ESTADO
  // ═══════════════════════════════════════════════════════════════

  Future<Map<String, dynamic>?> getSystemState() async {
    if (_controller != null) {
      return await _controller!.getSystemState();
    }
    return null;
  }

  Future<Map<String, String>> getDeviceInfo() async {
    if (_controller != null) {
      return await _controller!.getDeviceInfo();
    }
    return {};
  }

  /// Pone el dispositivo en modo Standby
  Future<bool> setStandby() async {
    if (_controller != null) {
      final success = await _controller!.setStandby();
      if (success) {
        if (_connectedDevice != null) {
          _connectedDevice!.isPowerOn = false;
        }
        notifyListeners();
      }
      return success;
    }
    return false;
  }

  /// Enciende el dispositivo desde standby
  Future<bool> powerOn({String mode = 'bluetooth'}) async {
    if (_controller != null) {
      final success = await _controller!.powerOn(mode: mode);
      if (success) {
        if (_connectedDevice != null) {
          _connectedDevice!.isPowerOn = true;
        }
        notifyListeners();
      }
      return success;
    }
    return false;
  }

  /// Toggle entre power on y standby
  Future<void> togglePower() async {
    if (_connectedDevice != null) {
      if (_connectedDevice!.isPowerOn) {
        await setStandby();
      } else {
        await powerOn();
      }
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // MODOS DE ENTRADA
  // ═══════════════════════════════════════════════════════════════

  /// Cambia a modo Bluetooth
  Future<void> setModeBluetooth() async {
    if (_controller != null) {
      await _controller!.setModeBluetooth();
      notifyListeners();
    }
  }

  /// Cambia a modo AUX
  Future<void> setModeAux() async {
    if (_controller != null) {
      await _controller!.setModeAux();
      notifyListeners();
    }
  }

  /// Cambia a modo Radio FM
  Future<void> setModeRadio() async {
    if (_controller != null) {
      await _controller!.setModeRadio();
      notifyListeners();
    }
  }


  /// Aplica un preset de ecualizador (0-5)
  Future<void> setEqPreset(int preset) async {
    if (_controller != null) {
      await _controller!.setEqPreset(preset);
      _currentEqPreset = preset;
      notifyListeners();
    }
  }

  /// Treble (agudos) actual, −6…+6
  int get eqTreble => BleUuids.eqTreble(_controller?.eqTone ?? BleUuids.eqToneNeutral);

  /// Bass (graves) actual, −6…+6
  int get eqBass => BleUuids.eqBass(_controller?.eqTone ?? BleUuids.eqToneNeutral);

  /// Cambia el treble conservando el bass y el preset actuales
  Future<void> setEqTreble(int treble) => _setEqTone(treble: treble, bass: eqBass);

  /// Cambia el bass conservando el treble y el preset actuales
  Future<void> setEqBass(int bass) => _setEqTone(treble: eqTreble, bass: bass);

  Future<void> _setEqTone({required int treble, required int bass}) async {
    if (_controller == null) return;
    final ok = await _controller!.setEqPreset(
      _currentEqPreset,
      tone: BleUuids.eqToneFrom(treble: treble, bass: bass),
    );
    if (ok && _connectedDevice != null) {
      // La bocina no actualiza el tono que informa con escrituras de la app:
      // guardar ambos para reconocer el valor viejo al reconectar
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt('eq_tone_written_${_connectedDevice!.id}', _controller!.eqTone);
        await prefs.setInt('eq_tone_reported_${_connectedDevice!.id}', _controller!.eqToneReported);
      } catch (e) {
        debugPrint('Error saving EQ tone: $e');
      }
    }
    notifyListeners();
  }

  /// Al conectar: usa el tono que escribió la app si la bocina no lo cambió desde entonces
  Future<void> _restoreEqTone(String deviceId) async {
    if (_controller == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      _controller!.eqTone = MonsterZoneController.resolveEqTone(
        reported: _controller!.eqToneReported,
        savedWritten: prefs.getInt('eq_tone_written_$deviceId'),
        savedReported: prefs.getInt('eq_tone_reported_$deviceId'),
      );
    } catch (e) {
      debugPrint('Error restoring EQ tone: $e');
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // RADIO FM
  // ═══════════════════════════════════════════════════════════════

  /// Sintoniza una frecuencia FM específica
  Future<void> setFmFrequency(double frequency) async {
    if (_controller != null) {
      final success = await _controller!.setFmFrequency(frequency);
      if (success) {
        _currentFmFrequency = frequency;
        notifyListeners();
      }
    }
  }

  /// Actualiza la frecuencia FM solo visualmente sin enviar comando BLE
  /// Usado por el slider durante el arrastre
  void updateFmFrequencyVisual(double frequency) {
    _currentFmFrequency = frequency;
    notifyListeners();
  }

  /// Incrementa la frecuencia FM en 0.1 MHz
  /// Usa la frecuencia actual del provider en vez de leer del dispositivo
  /// para evitar problemas con lecturas desactualizadas
  Future<void> fmFrequencyUp() async {
    if (_controller != null) {
      // Calcular nueva frecuencia basada en el valor actual del provider
      double newFreq = (_currentFmFrequency + 0.1).clamp(87.5, 108.0);
      // Redondear a 1 decimal para evitar problemas de precisión de punto flotante
      newFreq = double.parse(newFreq.toStringAsFixed(1));
      await setFmFrequency(newFreq);
    }
  }

  /// Decrementa la frecuencia FM en 0.1 MHz
  /// Usa la frecuencia actual del provider en vez de leer del dispositivo
  /// para evitar problemas con lecturas desactualizadas
  Future<void> fmFrequencyDown() async {
    if (_controller != null) {
      // Calcular nueva frecuencia basada en el valor actual del provider
      double newFreq = (_currentFmFrequency - 0.1).clamp(87.5, 108.0);
      // Redondear a 1 decimal para evitar problemas de precisión de punto flotante
      newFreq = double.parse(newFreq.toStringAsFixed(1));
      await setFmFrequency(newFreq);
    }
  }

  /// Obtiene la frecuencia FM actual del dispositivo
  Future<void> refreshFmFrequency() async {
    if (_controller != null) {
      final freq = await _controller!.getCurrentFmFrequency();
      if (freq != null) {
        _currentFmFrequency = freq;
        notifyListeners();
      }
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // GESTIÓN DE PRESETS DE FM
  // ═══════════════════════════════════════════════════════════════

  /// Carga los presets guardados
  Future<void> loadFmPresets() async {
    _fmPresets = await _fmPresetsService.loadPresets();
    notifyListeners();
  }

  /// Agrega un nuevo preset de FM
  Future<bool> addFmPreset(String name, double frequency) async {
    if (_fmPresets.length >= FmPresetsService.maxPresets) {
      return false;
    }

    final success = await _fmPresetsService.addPreset(name, frequency);
    if (success) {
      await loadFmPresets();
    }
    return success;
  }

  /// Actualiza un preset existente
  Future<bool> updateFmPreset(int id, {String? name, double? frequency}) async {
    final success = await _fmPresetsService.updatePreset(id, name: name, frequency: frequency);
    if (success) {
      await loadFmPresets();
    }
    return success;
  }

  /// Elimina un preset
  Future<bool> deleteFmPreset(int id) async {
    final success = await _fmPresetsService.deletePreset(id);
    if (success) {
      await loadFmPresets();
    }
    return success;
  }

  /// Sintoniza un preset
  Future<void> tuneFmPreset(FmPreset preset) async {
    await setFmFrequency(preset.frequency);
  }

  /// Guarda la frecuencia actual como preset
  Future<bool> saveCurrentAsPreset(String name) async {
    return await addFmPreset(name, _currentFmFrequency);
  }

  // ═══════════════════════════════════════════════════════════════
  // ALARMAS
  // ═══════════════════════════════════════════════════════════════

  /// Sincroniza la hora actual con la bocina
  Future<bool> syncTime() async {
    if (_controller != null) {
      return await _controller!.syncTime(use24h: _clock24h);
    }
    return false;
  }

  /// Formato de la pantalla de la bocina. La bocina no lo informa: se guarda
  /// en la app y se impone en cada sincronización de hora.
  bool _clock24h = false;
  bool get clock24h => _clock24h;

  /// Cambia el formato 12/24 h y sincroniza la hora para aplicarlo
  Future<bool> setClock24h(bool value) async {
    _clock24h = value;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('clock_24h', value);
    } catch (e) {
      debugPrint('Error saving clock format: $e');
    }
    return syncTime();
  }

  Future<void> _loadClockFormat() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _clock24h = prefs.getBool('clock_24h') ?? false;
    } catch (e) {
      debugPrint('Error loading clock format: $e');
    }
  }

  /// Configura una alarma
  /// IMPORTANTE: Envía AMBAS alarmas al dispositivo (protocolo requiere ambos slots)
  Future<bool> setAlarm(Alarm alarm) async {
    if (_controller != null) {
      alarm = alarm.copyWith(armedAt: DateTime.now());
      // Actualizar estado local primero
      if (alarm.slot == 1) {
        _alarm1 = alarm;
      } else {
        _alarm2 = alarm;
      }

      // Enviar ambas alarmas al dispositivo
      final success = await _controller!.setAlarms(slot1: _alarm1, slot2: _alarm2);
      if (success) {
        // Guardar alarma en SharedPreferences
        await _saveAlarm(alarm);
        notifyListeners();
      } else {
        // Revertir cambio si falló
        if (alarm.slot == 1) {
          _alarm1 = null;
        } else {
          _alarm2 = null;
        }
      }
      return success;
    }
    return false;
  }

  /// Activa o desactiva una alarma
  /// IMPORTANTE: Envía AMBAS alarmas al dispositivo (protocolo requiere ambos slots)
  Future<bool> toggleAlarm(int slot) async {
    final alarm = slot == 1 ? _alarm1 : _alarm2;
    if (alarm == null || _controller == null) return false;

    // Crear copia con estado invertido
    final updatedAlarm = alarm.copyWith(enabled: !alarm.enabled, armedAt: DateTime.now());

    // Actualizar estado local
    if (slot == 1) {
      _alarm1 = updatedAlarm;
    } else {
      _alarm2 = updatedAlarm;
    }

    // Enviar ambas alarmas al dispositivo
    final success = await _controller!.setAlarms(slot1: _alarm1, slot2: _alarm2);
    if (success) {
      // Guardar alarma actualizada
      await _saveAlarm(updatedAlarm);
      notifyListeners();
    } else {
      // Revertir cambio si falló
      if (slot == 1) {
        _alarm1 = alarm;
      } else {
        _alarm2 = alarm;
      }
    }
    return success;
  }

  /// Elimina una alarma
  /// IMPORTANTE: Envía AMBAS alarmas al dispositivo (protocolo requiere ambos slots)
  Future<bool> deleteAlarm(int slot) async {
    if (_controller != null) {
      // Guardar alarma anterior por si falla
      final previousAlarm = slot == 1 ? _alarm1 : _alarm2;

      // Actualizar estado local
      if (slot == 1) {
        _alarm1 = null;
      } else {
        _alarm2 = null;
      }

      // Enviar ambas alarmas al dispositivo
      final success = await _controller!.setAlarms(slot1: _alarm1, slot2: _alarm2);
      if (success) {
        // Eliminar alarma de SharedPreferences
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.remove('alarm_slot_$slot');
          debugPrint('Deleted Alarm $slot from storage');
        } catch (e) {
          debugPrint('Error deleting alarm from storage: $e');
        }
        notifyListeners();
      } else {
        // Revertir cambio si falló
        if (slot == 1) {
          _alarm1 = previousAlarm;
        } else {
          _alarm2 = previousAlarm;
        }
      }
      return success;
    }
    return false;
  }

  /// Obtiene una alarma por slot
  Alarm? getAlarm(int slot) {
    return slot == 1 ? _alarm1 : _alarm2;
  }

  /// Crea una alarma por defecto para un slot
  Alarm createDefaultAlarm(int slot) {
    return Alarm(
      slot: slot,
      time: const TimeOfDay(hour: 7, minute: 0),
      isPM: false,
      repeat: AlarmRepeat.mondayFriday,
      sound: AlarmSound.fm,
      enabled: false,
    );
  }

  @override
  void dispose() {
    _alarmExpiryTimer?.cancel();
    _bluetoothService.dispose();
    super.dispose();
  }
}
