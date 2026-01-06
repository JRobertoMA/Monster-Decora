import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import '../providers/bluetooth_provider.dart';
import 'fm_radio_screen.dart';

class ControlScreen extends StatelessWidget {
  const ControlScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Control de Bocina'),
        centerTitle: true,
        backgroundColor: Colors.purple,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.bluetooth_disabled),
            onPressed: () async {
              final provider =
                  Provider.of<BluetoothProvider>(context, listen: false);
              await provider.disconnectDevice();
              if (context.mounted) {
                Navigator.pop(context);
              }
            },
          ),
        ],
      ),
      body: Consumer<BluetoothProvider>(
        builder: (context, provider, child) {
          final device = provider.connectedDevice;

          if (device == null) {
            return const Center(
              child: Text('No hay dispositivo conectado'),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Device Info Card
                Card(
                  elevation: 4,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.speaker,
                          size: 80,
                          color: Colors.purple,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          device.name,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.check_circle,
                              color: Colors.green,
                              size: 16,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Conectado',
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 30),

                // Volume Control
                Card(
                  elevation: 4,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Volumen',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            const Icon(Icons.volume_down),
                            Expanded(
                              child: Slider(
                                value: device.volume.toDouble(),
                                min: 0,
                                max: 32, // Volumen máximo confirmado
                                divisions: 32,
                                label: '${device.volume}/32',
                                activeColor: Colors.purple,
                                onChanged: (value) {
                                  provider.setVolume(value.toInt());
                                },
                              ),
                            ),
                            const Icon(Icons.volume_up),
                          ],
                        ),
                        Center(
                          child: Text(
                            '${device.volume}/32',
                            style: const TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                              color: Colors.purple,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 30),

                // Power Button
                Card(
                  elevation: 6,
                  color: Colors.red[50],
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Center(
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          await provider.togglePower();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('⚡ Comando de encendido/apagado enviado'),
                                duration: Duration(seconds: 2),
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.power_settings_new, size: 32),
                        label: const Text(
                          'ENCENDER / APAGAR',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red[700],
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 32,
                            vertical: 20,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // Equalizer Control
                Card(
                  elevation: 4,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.equalizer, color: Colors.deepPurple),
                            SizedBox(width: 8),
                            Text(
                              'Ecualizador',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _EQButton(
                              label: 'Flat',
                              eqNumber: 1,
                              onPressed: () => provider.setEqualizer(0),
                            ),
                            _EQButton(
                              label: 'Jazz',
                              eqNumber: 2,
                              onPressed: () => provider.setEqualizer(1),
                            ),
                            _EQButton(
                              label: 'Rock',
                              eqNumber: 3,
                              onPressed: () => provider.setEqualizer(2),
                            ),
                            _EQButton(
                              label: 'Pop',
                              eqNumber: 4,
                              onPressed: () => provider.setEqualizer(3),
                            ),
                            _EQButton(
                              label: 'Classic',
                              eqNumber: 5,
                              onPressed: () => provider.setEqualizer(4),
                            ),
                            _EQButton(
                              label: 'Default',
                              eqNumber: 6,
                              onPressed: () => provider.setEqualizer(5),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 30),

                // Input Mode Selection
                Card(
                  elevation: 4,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.input, color: Colors.teal),
                            SizedBox(width: 8),
                            Text(
                              'Modo de Entrada',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: () => provider.setModeBluetooth(),
                                icon: const Icon(Icons.bluetooth),
                                label: const Text('Bluetooth'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.blue[700],
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 16),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: () => provider.setModeAux(),
                                icon: const Icon(Icons.cable),
                                label: const Text('AUX'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.orange[700],
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 16),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: () => provider.setModeRadio(),
                                icon: const Icon(Icons.radio),
                                label: const Text('Radio'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.green[700],
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 16),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // Botón grande de Radio FM
                Card(
                  elevation: 4,
                  color: Colors.deepPurple,
                  child: InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const FmRadioScreen(),
                        ),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.radio,
                            size: 48,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 16),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Radio FM',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'Control completo de frecuencia y presets',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.white70,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.arrow_forward_ios,
                            color: Colors.white,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 30),

                // Control de Luces RGB - Presets
                Card(
                  elevation: 4,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.lightbulb, color: Colors.amber),
                            SizedBox(width: 8),
                            Text(
                              'Control de Luces RGB',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _ColorPresetButton(
                              label: 'Rojo',
                              color: Colors.red[700]!,
                              onPressed: () async {
                                await provider.setColorPreset(2);
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('💡 Luz Roja activada'),
                                      duration: Duration(seconds: 1),
                                    ),
                                  );
                                }
                              },
                            ),
                            _ColorPresetButton(
                              label: 'Azul',
                              color: Colors.blue[700]!,
                              onPressed: () async {
                                await provider.setColorPreset(3);
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('💡 Luz Azul activada'),
                                      duration: Duration(seconds: 1),
                                    ),
                                  );
                                }
                              },
                            ),
                            _ColorPresetButton(
                              label: 'Verde',
                              color: Colors.green[700]!,
                              onPressed: () async {
                                await provider.setColorPreset(4);
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('💡 Luz Verde activada'),
                                      duration: Duration(seconds: 1),
                                    ),
                                  );
                                }
                              },
                            ),
                            _ColorPresetButton(
                              label: 'Magenta',
                              color: Colors.pink[400]!,
                              onPressed: () async {
                                await provider.setColorPreset(5);
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('💡 Luz Magenta activada'),
                                      duration: Duration(seconds: 1),
                                    ),
                                  );
                                }
                              },
                            ),
                            _ColorPresetButton(
                              label: 'Amarillo',
                              color: Colors.yellow[700]!,
                              textColor: Colors.black,
                              onPressed: () async {
                                await provider.setColorPreset(6);
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('💡 Luz Amarilla activada'),
                                      duration: Duration(seconds: 1),
                                    ),
                                  );
                                }
                              },
                            ),
                            _ColorPresetButton(
                              label: 'Cyan',
                              color: Colors.cyan[400]!,
                              textColor: Colors.black,
                              onPressed: () async {
                                await provider.setColorPreset(7);
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('💡 Luz Cyan activada'),
                                      duration: Duration(seconds: 1),
                                    ),
                                  );
                                }
                              },
                            ),
                            _ColorPresetButton(
                              label: 'Rosa',
                              color: Colors.pink[200]!,
                              textColor: Colors.black,
                              onPressed: () async {
                                await provider.setColorPreset(8);
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('💡 Luz Rosa/Blanco activada'),
                                      duration: Duration(seconds: 1),
                                    ),
                                  );
                                }
                              },
                            ),
                            _ColorPresetButton(
                              label: 'Apagar',
                              color: Colors.grey[800]!,
                              icon: Icons.power_settings_new,
                              onPressed: () async {
                                await provider.setLightsOff();
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('💡 Luces apagadas'),
                                      duration: Duration(seconds: 1),
                                    ),
                                  );
                                }
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // Control de Brillo de LEDs
                Card(
                  elevation: 4,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.brightness_6, color: Colors.orange),
                            SizedBox(width: 8),
                            Text(
                              'Intensidad de Luz',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            const Icon(Icons.brightness_low),
                            Expanded(
                              child: Slider(
                                value: provider.ledBrightness.toDouble(),
                                min: 0,
                                max: 100,
                                divisions: 20,
                                label: '${provider.ledBrightness}%',
                                onChanged: (value) {
                                  provider.setLedBrightness(value.toInt());
                                },
                              ),
                            ),
                            const Icon(Icons.brightness_high),
                            const SizedBox(width: 8),
                            Text(
                              '${provider.ledBrightness}%',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Ajusta el brillo global de los LEDs (0-100%)',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // Selector de Color Personalizado
                Card(
                  elevation: 4,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.palette, color: Colors.purple),
                            SizedBox(width: 8),
                            Text(
                              'Color Personalizado',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: () {
                            Color pickerColor = Colors.red;

                            showDialog(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: const Text('Elige un color'),
                                content: SingleChildScrollView(
                                  child: ColorPicker(
                                    pickerColor: pickerColor,
                                    onColorChanged: (Color color) {
                                      pickerColor = color;
                                    },
                                    pickerAreaHeightPercent: 0.8,
                                  ),
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(context),
                                    child: const Text('Cancelar'),
                                  ),
                                  ElevatedButton(
                                    onPressed: () async {
                                      // Enviar color con el brillo actual
                                      await provider.setRgbColor(
                                        pickerColor.red,
                                        pickerColor.green,
                                        pickerColor.blue,
                                        brightness: (provider.ledBrightness * 2.55).toInt(),
                                      );

                                      if (context.mounted) {
                                        Navigator.pop(context);
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              '💡 Color personalizado aplicado: '
                                              'R=${pickerColor.red} G=${pickerColor.green} B=${pickerColor.blue}',
                                            ),
                                            duration: const Duration(seconds: 2),
                                          ),
                                        );
                                      }
                                    },
                                    child: const Text('Aplicar'),
                                  ),
                                ],
                              ),
                            );
                          },
                          icon: const Icon(Icons.color_lens),
                          label: const Text('Abrir Rueda de Color'),
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.all(16),
                            backgroundColor: Colors.purple,
                            foregroundColor: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Selecciona cualquier color de la rueda para crear efectos personalizados',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 30),

                // DEBUG - Comandos Avanzados
                Card(
                  elevation: 4,
                  color: Colors.grey[900],
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.bug_report, color: Colors.amber),
                            SizedBox(width: 8),
                            Text(
                              'DEBUG - Comandos Avanzados',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: () async {
                                  final state = await provider.controller?.getSystemState();
                                  if (context.mounted && state != null) {
                                    showDialog(
                                      context: context,
                                      builder: (context) => AlertDialog(
                                        title: const Text('Estado del Sistema'),
                                        content: Text('Raw: ${state['raw']}\n'
                                            'Byte 0: 0x${state['byte0'].toRadixString(16).padLeft(2, '0').toUpperCase()}\n'
                                            'Byte 1: 0x${state['byte1'].toRadixString(16).padLeft(2, '0').toUpperCase()}\n'
                                            'Byte 2: 0x${state['byte2'].toRadixString(16).padLeft(2, '0').toUpperCase()}\n'
                                            'Byte 3: 0x${state['byte3'].toRadixString(16).padLeft(2, '0').toUpperCase()}'),
                                        actions: [
                                          TextButton(
                                            onPressed: () => Navigator.pop(context),
                                            child: const Text('Cerrar'),
                                          ),
                                        ],
                                      ),
                                    );
                                  }
                                },
                                icon: const Icon(Icons.info_outline, size: 16),
                                label: const Text('Leer Estado', style: TextStyle(fontSize: 12)),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.blue[700],
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: () {
                                  showDialog(
                                    context: context,
                                    builder: (context) => _ManualCommandDialog(provider: provider),
                                  );
                                },
                                icon: const Icon(Icons.keyboard, size: 16),
                                label: const Text('Comando Manual', style: TextStyle(fontSize: 12)),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.green[700],
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                // Battery Status
                Card(
                  elevation: 4,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(
                              device.batteryLevel > 20
                                  ? Icons.battery_full
                                  : Icons.battery_alert,
                              color: device.batteryLevel > 20
                                  ? Colors.green
                                  : Colors.red,
                            ),
                            const SizedBox(width: 12),
                            const Text(
                              'Batería',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          '${device.batteryLevel}%',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}




/// Botón de Ecualizador
class _EQButton extends StatelessWidget {
  final String label;
  final int eqNumber;
  final VoidCallback onPressed;

  const _EQButton({
    required this.label,
    required this.eqNumber,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(4.0),
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.deepPurple,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'EQ-$eqNumber',
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Botón de Color Preset
class _ColorPresetButton extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onPressed;
  final Color? textColor;
  final IconData? icon;

  const _ColorPresetButton({
    required this.label,
    required this.color,
    required this.onPressed,
    this.textColor,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(4.0),
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: textColor ?? Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          elevation: 3,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 16),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Botón de Debug compacto
class _DebugButton extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onPressed;
  final Color? textColor;

  const _DebugButton({
    required this.label,
    required this.color,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: textColor ?? Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        minimumSize: const Size(0, 36),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
      ),
    );
  }
}

/// Helper para enviar comandos raw desde debug
Future<void> _sendRawCommand(
  BluetoothProvider provider,
  BuildContext context,
  List<int> bytes,
  String handleName,
) async {
  // Por ahora usar sendSystemCommand para handle 0x0024
  // Para otros handles necesitamos métodos específicos
  if (bytes.length >= 3 && handleName == 'Handle 0x0024') {
    await provider.controller?.sendSystemCommand(bytes[0], bytes[1], bytes[2]);
  } else {
    // Para otros handles, mostrar mensaje
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('⚠️ $handleName: ${bytes.map((b) => b.toRadixString(16).padLeft(2, '0').toUpperCase()).join('-')}'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }
}

/// Diálogo para enviar comandos manuales
class _ManualCommandDialog extends StatefulWidget {
  final BluetoothProvider provider;

  const _ManualCommandDialog({required this.provider});

  @override
  State<_ManualCommandDialog> createState() => _ManualCommandDialogState();
}

class _ManualCommandDialogState extends State<_ManualCommandDialog> {
  final _handleController = TextEditingController(text: '0x0024');
  final _bytesController = TextEditingController();
  String _result = '';

  @override
  void dispose() {
    _handleController.dispose();
    _bytesController.dispose();
    super.dispose();
  }

  void _sendCommand() async {
    try {
      // Parsear handle
      final handleStr = _handleController.text.trim();
      if (!handleStr.startsWith('0x')) {
        setState(() => _result = '❌ Handle debe empezar con 0x');
        return;
      }

      // Parsear bytes (formato: 80-FA-EA-00 o 80FAEA00)
      final bytesStr = _bytesController.text.trim().toUpperCase();
      final cleanBytes = bytesStr.replaceAll('-', '').replaceAll(' ', '');

      if (cleanBytes.isEmpty || cleanBytes.length % 2 != 0) {
        setState(() => _result = '❌ Bytes inválidos. Usa formato: 80-FA-EA o 80FAEA');
        return;
      }

      // Convertir a lista de enteros
      final bytes = <int>[];
      for (int i = 0; i < cleanBytes.length; i += 2) {
        final byteStr = cleanBytes.substring(i, i + 2);
        bytes.add(int.parse(byteStr, radix: 16));
      }

      // Mapeo de handles a UUIDs de características
      final handleToUuid = {
        '0x0024': 'f793f4fa-b2d3-7aa0-e746-99ebd1ff0000', // D0 System Write
        '0x002c': '00ce52b4-ee94-6995-c546-2c54d3ff0000', // D1 Volume Write
        '0x0034': 'f043f959-5d65-c496-dd40-573ad5ff0000', // D2 EQ Write
        '0x003c': '19227660-0dc6-e6b3-744d-2cbfd9ff0000', // D3 Light Write
        '0x0044': '28b6c76d-12c9-b0b2-cb41-ea96ddff0000', // D6 Alarm Write
        '0x004c': '686a2964-79c0-c39c-f044-697ce1ff0000', // D8 Pass-Through Write
        // 0x0054: UUID desconocido - handle de radio FM no encontrado en características
      };

      // Verificar si es el handle de Radio FM (no soportado aún)
      if (handleStr == '0x0054') {
        setState(() => _result = '⚠️ Handle 0x0054 (Radio FM): UUID desconocido.\n\n'
            'Este servicio solo aparece después de activar el modo Radio FM.\n'
            'Solución temporal: Activa Radio FM primero (0x0024 → 84-03-6B).');
        return;
      }

      final uuid = handleToUuid[handleStr];
      if (uuid == null) {
        setState(() => _result = '❌ Handle desconocido: $handleStr\n\n'
            'Handles soportados:\n'
            '• 0x0024 (Sistema)\n'
            '• 0x002c (Volumen)\n'
            '• 0x0034 (Ecualizador)\n'
            '• 0x003c (Luces RGB)\n'
            '• 0x0044 (Alarmas)\n'
            '• 0x004c (Pass-Through)');
        return;
      }

      // Enviar comando usando método genérico
      final success = await widget.provider.controller?.writeToCharacteristic(uuid, bytes);

      if (success == true) {
        setState(() => _result = '✅ Enviado: $handleStr -> ${bytes.map((b) => b.toRadixString(16).padLeft(2, '0').toUpperCase()).join('-')}');
      } else {
        setState(() => _result = '❌ Error al enviar comando');
      }
    } catch (e) {
      setState(() => _result = '❌ Error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.keyboard, color: Colors.green),
          SizedBox(width: 8),
          Text('Comando Manual'),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Envía comandos BLE Write manualmente',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 16),

            // Handle
            TextField(
              controller: _handleController,
              decoration: const InputDecoration(
                labelText: 'Handle',
                hintText: '0x0024',
                prefixIcon: Icon(Icons.tag),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),

            // Bytes
            TextField(
              controller: _bytesController,
              decoration: const InputDecoration(
                labelText: 'Bytes (hex)',
                hintText: '80-FA-EA-00  o  80FAEA00',
                prefixIcon: Icon(Icons.data_array),
                border: OutlineInputBorder(),
              ),
              textCapitalization: TextCapitalization.characters,
            ),
            const SizedBox(height: 16),

            // Botones rápidos
            const Text(
              'Ejemplos rápidos:',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: [
                _QuickFillButton(
                  label: 'Power ON',
                  handle: '0x0024',
                  bytes: '80-FA-EA-00',
                  onTap: () {
                    _handleController.text = '0x0024';
                    _bytesController.text = '80-FA-EA-00';
                  },
                ),
                _QuickFillButton(
                  label: 'Standby',
                  handle: '0x002c',
                  bytes: '00-00-00',
                  onTap: () {
                    _handleController.text = '0x002c';
                    _bytesController.text = '00-00-00';
                  },
                ),
                _QuickFillButton(
                  label: 'Radio ON',
                  handle: '0x0054',
                  bytes: '30-05',
                  onTap: () {
                    _handleController.text = '0x0054';
                    _bytesController.text = '30-05';
                  },
                ),
                _QuickFillButton(
                  label: 'Luz Roja',
                  handle: '0x003c',
                  bytes: '32-00-00-00-02-09-32',
                  onTap: () {
                    _handleController.text = '0x003c';
                    _bytesController.text = '32-00-00-00-02-09-32';
                  },
                ),
              ],
            ),

            if (_result.isNotEmpty) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _result.startsWith('✅')
                      ? Colors.green[50]
                      : _result.startsWith('❌')
                          ? Colors.red[50]
                          : Colors.orange[50],
                  border: Border.all(
                    color: _result.startsWith('✅')
                        ? Colors.green
                        : _result.startsWith('❌')
                            ? Colors.red
                            : Colors.orange,
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _result,
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cerrar'),
        ),
        ElevatedButton.icon(
          onPressed: _sendCommand,
          icon: const Icon(Icons.send, size: 18),
          label: const Text('Enviar'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.green[700],
            foregroundColor: Colors.white,
          ),
        ),
      ],
    );
  }
}

/// Botón de relleno rápido
class _QuickFillButton extends StatelessWidget {
  final String label;
  final String handle;
  final String bytes;
  final VoidCallback onTap;

  const _QuickFillButton({
    required this.label,
    required this.handle,
    required this.bytes,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.blue[50],
          border: Border.all(color: Colors.blue[300]!),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          label,
          style: TextStyle(fontSize: 11, color: Colors.blue[800]),
        ),
      ),
    );
  }
}
