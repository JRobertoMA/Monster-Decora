import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/bluetooth_provider.dart';
import '../models/light_preset.dart';

/// Pantalla de control de luces RGB (imitando la app original)
class LightingScreen extends StatefulWidget {
  const LightingScreen({super.key});

  @override
  State<LightingScreen> createState() => _LightingScreenState();
}

class _LightingScreenState extends State<LightingScreen> {
  Color _selectedColor = Colors.red;

  @override
  Widget build(BuildContext context) {
    return Consumer<BluetoothProvider>(
      builder: (context, provider, child) {
        if (provider.connectedDevice == null) {
          return const Center(
            child: Text(
              'No device connected',
              style: TextStyle(color: Colors.white),
            ),
          );
        }

        return SingleChildScrollView(
          child: Column(
            children: [
              const SizedBox(height: 40),

              // Rueda de color con botón de power en el centro
              _buildColorWheel(provider),

              const SizedBox(height: 30),

              // Toggle de Cycle Color (sincronizado con provider)
              _buildCycleColorToggle(provider),

              const SizedBox(height: 20),

              // Slider de intensidad de luz
              _buildBrightnessSlider(provider),

              const SizedBox(height: 20),

              // Botones de presets de color
              _buildColorPresets(provider),

              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }


  /// Rueda de color con botón de power en el centro
  Widget _buildColorWheel(BluetoothProvider provider) {
    return GestureDetector(
      onPanUpdate: (details) {
        _handleColorSelection(details.localPosition, sendCommand: false);
      },
      onPanEnd: (details) {
        // Enviar comando solo al soltar
        _applySelectedColor(provider);
      },
      onTapUp: (details) {
        _handleColorSelection(details.localPosition, sendCommand: true);
      },
      child: SizedBox(
        width: 350,
        height: 350,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Rueda de color
            CustomPaint(
              size: const Size(350, 350),
              painter: ColorWheelPainter(),
            ),

            // Marcador del color activo (en su tono, sobre el anillo)
            if (provider.activeLightHue != null)
              _buildActiveColorMarker(
                provider.activeLightHue!,
                provider.activeLightColor ?? Colors.white,
              ),

            // Círculo negro del centro
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: Colors.black,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.red, width: 2),
              ),
            ),

            // Botón de power en el centro
            GestureDetector(
              onTap: () {
                // Toggle lights on/off
                if (provider.ledBrightness > 0) {
                  // Apagar las luces usando el comando BLE correcto
                  provider.setLightsOff();
                } else {
                  // Encender con el último color seleccionado o blanco por defecto
                  _applySelectedColor(provider);
                }
              },
              child: Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  color: Colors.grey[850],
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: CustomPaint(
                    size: const Size(50, 50),
                    painter: PowerIconPainter(
                      color: provider.activeLightColor ?? _selectedColor,
                      isOn: provider.ledBrightness > 0,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Toggle de Cycle Color
  Widget _buildCycleColorToggle(BluetoothProvider provider) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.grey[800],
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Cycle Color',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
            ),
          ),
          Switch(
            value: provider.isCycleMode,
            activeThumbColor: Colors.deepOrange,
            onChanged: (value) {
              if (value) {
                // Activar modo ruleta (preset 1)
                provider.setColorPreset(1);
              } else {
                // Volver al color seleccionado
                _applySelectedColor(provider);
              }
            },
          ),
        ],
      ),
    );
  }

  /// Slider de intensidad de luz (0-100)
  Widget _buildBrightnessSlider(BluetoothProvider provider) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.grey[800],
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Brightness',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                '${provider.ledBrightness}%',
                style: TextStyle(
                  color: Colors.deepOrange,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.brightness_low, color: Colors.white, size: 20),
              Expanded(
                child: Slider(
                  value: provider.ledBrightness.toDouble(),
                  min: 0,
                  max: 100,
                  divisions: 100,
                  activeColor: Colors.deepOrange,
                  inactiveColor: Colors.grey[600],
                  onChanged: (value) {
                    // Solo actualiza la visualización, no envía el comando
                    provider.updateLedBrightnessVisual(value.toInt());
                  },
                  onChangeEnd: (value) {
                    // Envía el comando solo cuando se suelta el slider
                    provider.setLedBrightness(value.toInt());
                  },
                ),
              ),
              const Icon(Icons.brightness_high, color: Colors.white, size: 20),
            ],
          ),
        ],
      ),
    );
  }

  /// Botones de presets de colores predeterminados
  Widget _buildColorPresets(BluetoothProvider provider) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[800],
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Color Presets',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 12),
          // Presets "C-1"…"C-8" de la bocina (colores según el manual)
          for (final row in [LightPreset.all.sublist(0, 4), LightPreset.all.sublist(4)]) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (final preset in row)
                  _buildPresetButton(
                    provider,
                    preset,
                    selected: provider.lightPreset == preset.number,
                  ),
              ],
            ),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }

  /// Botón individual de preset de color; el activo lleva borde blanco grueso
  Widget _buildPresetButton(
    BluetoothProvider provider,
    LightPreset preset, {
    required bool selected,
  }) {
    final isCycle = preset.number == LightPreset.cycle;
    final isWhite = preset.number == 8;
    return GestureDetector(
      onTap: () {
        provider.setColorPreset(preset.number);
      },
      child: Column(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: isCycle ? null : preset.color,
              gradient: isCycle
                  ? const SweepGradient(colors: [
                      Colors.red, Colors.yellow, Colors.green,
                      Colors.cyan, Colors.blue, Colors.purple, Colors.red,
                    ])
                  : null,
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? Colors.white : Colors.white24,
                width: selected ? 4 : 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: preset.color.withValues(alpha: selected ? 0.9 : 0.5),
                  blurRadius: selected ? 14 : 8,
                  spreadRadius: selected ? 3 : 2,
                ),
              ],
            ),
            child: Icon(
              isCycle ? Icons.sync : (selected ? Icons.check : null),
              color: isWhite ? Colors.black : Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'C-${preset.number} ${preset.label}',
            style: TextStyle(
              color: selected ? Colors.white : Colors.grey[400],
              fontSize: 10,
              fontWeight: selected ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  /// Punto del color activo sobre el anillo de la rueda.
  /// El tono 0° está a la derecha y crece en sentido horario, igual que el
  /// SweepGradient de [ColorWheelPainter] y que [_handleColorSelection].
  Widget _buildActiveColorMarker(double hue, Color color) {
    const ringRadius = (60 + 175) / 2; // mitad del anillo (interior 60, exterior 175)
    final angle = hue * math.pi / 180;
    return Transform.translate(
      offset: Offset(math.cos(angle) * ringRadius, math.sin(angle) * ringRadius),
      child: IgnorePointer(
        child: Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 4),
            boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 6)],
          ),
        ),
      ),
    );
  }

  /// Maneja la selección de color en la rueda
  void _handleColorSelection(Offset position, {bool sendCommand = false}) {
    final center = const Offset(175, 175); // Centro de la rueda (350/2)
    final dx = position.dx - center.dx;
    final dy = position.dy - center.dy;
    final distance = math.sqrt(dx * dx + dy * dy);

    // Solo seleccionar si está en el anillo (no en el centro)
    if (distance < 60 || distance > 175) return;

    // Calcular ángulo y color
    final angle = math.atan2(dy, dx);
    final hue = (angle * 180 / math.pi + 360) % 360;

    setState(() {
      _selectedColor = HSVColor.fromAHSV(1.0, hue, 1.0, 1.0).toColor();
    });

    // Aplicar color solo si se especifica (para tap inmediato)
    if (sendCommand) {
      _applySelectedColor(context.read<BluetoothProvider>());
    }
  }

  /// Aplica el color seleccionado al dispositivo con brillo máximo
  void _applySelectedColor(BluetoothProvider provider) {
    // Usar los nuevos getters .r, .g, .b que están en rango 0.0-1.0
    provider.setRgbColor(
      (_selectedColor.r * 255.0).round().clamp(0, 255),
      (_selectedColor.g * 255.0).round().clamp(0, 255),
      (_selectedColor.b * 255.0).round().clamp(0, 255),
    );
  }
}

/// Painter para la rueda de color
class ColorWheelPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    // Dibujar gradiente circular de colores
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Crear gradiente cónico (sweep gradient)
    const colors = [
      Color(0xFFFF0000), // Rojo
      Color(0xFFFFFF00), // Amarillo
      Color(0xFF00FF00), // Verde
      Color(0xFF00FFFF), // Cyan
      Color(0xFF0000FF), // Azul
      Color(0xFFFF00FF), // Magenta
      Color(0xFFFF0000), // Rojo (cierra el círculo)
    ];

    final sweepGradient = SweepGradient(
      colors: colors,
      stops: const [0.0, 0.17, 0.33, 0.5, 0.67, 0.83, 1.0],
    );

    final paint = Paint()
      ..shader = sweepGradient.createShader(rect)
      ..style = PaintingStyle.fill;

    // Dibujar círculo completo
    canvas.drawCircle(center, radius, paint);

    // Dibujar círculo negro en el centro (para hacer un anillo)
    final centerPaint = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.fill;

    canvas.drawCircle(center, 60, centerPaint);
  }

  @override
  bool shouldRepaint(ColorWheelPainter oldDelegate) => false;
}

/// Painter para el ícono de power personalizado
class PowerIconPainter extends CustomPainter {
  final Color color;
  final bool isOn;

  PowerIconPainter({required this.color, required this.isOn});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = isOn ? color : Colors.grey[600]!
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 4;

    // Dibujar arco (símbolo de power)
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      math.pi * 0.7,
      math.pi * 1.6,
      false,
      paint,
    );

    // Dibujar línea vertical (parte superior del símbolo de power)
    canvas.drawLine(
      Offset(center.dx, center.dy - radius),
      Offset(center.dx, center.dy - 2),
      paint,
    );
  }

  @override
  bool shouldRepaint(PowerIconPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.isOn != isOn;
  }
}
