import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/monster_device.dart';
import '../models/fm_preset.dart';
import '../models/alarm.dart';
import '../services/bluetooth_service.dart';
import '../services/monster_zone_controller.dart';
import '../services/fm_presets_service.dart';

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

  // Estado de Alarmas
  Alarm? _alarm1;
  Alarm? _alarm2;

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

    // Suscribirse a notificaciones del sistema (FM, Standby, Power)
    _controller!.subscribeToSystemNotifications().listen((notification) {
      final type = notification['type'] as String;
      final data = notification['data'];

      if (type == 'fm_frequency') {
        _currentFmFrequency = data as double;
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

    // Suscribirse a notificaciones de RGB
    _controller!.subscribeToRgbNotifications().listen((rgbState) {
      // Actualizar el brillo si cambió desde el botón físico
      final brightness = rgbState['brightness'] as int;
      _ledBrightness = brightness;

      // Actualizar último color (ya vienen en formato Monster 0-100)
      _lastR = rgbState['r'] as int;
      _lastG = rgbState['g'] as int;
      _lastB = rgbState['b'] as int;
      _lastW = rgbState['w'] as int;

      // Actualizar también el color base (asumiendo que viene al 100% del hardware)
      // Si el brillo es 100, el color actual ES el color base
      if (_ledBrightness == 100) {
        _baseR = _lastR;
        _baseG = _lastG;
        _baseB = _lastB;
        _baseW = _lastW;
      }

      notifyListeners();
    });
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
        case 5: // Magenta
          _baseR = 100; _baseG = 0; _baseB = 100; _baseW = 0;
          _lastR = 100; _lastG = 0; _lastB = 100; _lastW = 0;
          break;
        case 6: // Amarillo/Naranja
          _baseR = 100; _baseG = 100; _baseB = 0; _baseW = 0;
          _lastR = 100; _lastG = 100; _lastB = 0; _lastW = 0;
          break;
        case 7: // Cyan
          _baseR = 0; _baseG = 100; _baseB = 100; _baseW = 0;
          _lastR = 0; _lastG = 100; _lastB = 100; _lastW = 0;
          break;
        case 8: // Rosa/Blanco
          _baseR = 100; _baseG = 100; _baseB = 100; _baseW = 100;
          _lastR = 100; _lastG = 100; _lastB = 100; _lastW = 100;
          break;
      }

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

      // Enviar con brightness=100 fijo (el brillo ya está aplicado en los valores RGB)
      await _controller!.setRgbColorMonster(
        r: _lastR,
        g: _lastG,
        b: _lastB,
        w: _lastW,
        brightness: 100, // Siempre 100 porque el brillo ya está en los valores RGB
      );
      notifyListeners();
    }
  }

  /// Establece el brillo de los LEDs (0-100) escalando el color base
  Future<void> setLedBrightness(int brightness) async {
    _ledBrightness = brightness.clamp(0, 100);

    if (_controller != null) {
      // Si hay un color base guardado, escalar por el nuevo brillo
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

    notifyListeners();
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
      return await _controller!.syncTime();
    }
    return false;
  }

  /// Configura una alarma
  /// IMPORTANTE: Envía AMBAS alarmas al dispositivo (protocolo requiere ambos slots)
  Future<bool> setAlarm(Alarm alarm) async {
    if (_controller != null) {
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
    final updatedAlarm = alarm.copyWith(enabled: !alarm.enabled);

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
      sleep: SleepMode.off,
    );
  }

  @override
  void dispose() {
    _bluetoothService.dispose();
    super.dispose();
  }
}
