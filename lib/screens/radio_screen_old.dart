import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/bluetooth_provider.dart';
import '../models/fm_preset.dart';

/// Pantalla de Radio FM con diseño circular (imitando la app original)
class RadioScreen extends StatelessWidget {
  const RadioScreen({super.key});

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
              const SizedBox(height: 20),

              // Dial circular de FM
              _buildCircularFmDial(context, provider),

              const SizedBox(height: 30),

              // Controles de navegación (Previous, Mute, Next)
              _buildNavigationControls(context, provider),

              const SizedBox(height: 20),

              // Presets (botones 1-10)
              _buildPresets(context, provider),

              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  /// Dial circular de FM con slider circular
  Widget _buildCircularFmDial(BuildContext context, BluetoothProvider provider) {
    return SizedBox(
      width: 350,
      height: 350,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Círculo exterior con borde rojo
          CustomPaint(
            size: const Size(350, 350),
            painter: CircularDialPainter(
              frequency: provider.currentFmFrequency,
            ),
          ),

          // Centro con frecuencia y corazón
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'FM',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                provider.currentFmFrequency.toStringAsFixed(1),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 48,
                  fontWeight: FontWeight.bold,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'MHz',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 16),

              // Botón de favorito (corazón)
              IconButton(
                icon: Icon(
                  _isCurrentFrequencyPreset(provider)
                      ? Icons.favorite
                      : Icons.favorite_border,
                  color: Colors.white,
                  size: 32,
                ),
                onPressed: () => _toggleFavorite(context, provider),
              ),
            ],
          ),

          // Slider circular interactivo
          GestureDetector(
            onPanUpdate: (details) {
              _handleCircularSlider(context, provider, details);
            },
            child: Container(
              width: 350,
              height: 350,
              color: Colors.transparent,
            ),
          ),
        ],
      ),
    );
  }

  /// Controles de navegación (Previous, Mute, Next)
  Widget _buildNavigationControls(BuildContext context, BluetoothProvider provider) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        // Previous
        Column(
          children: [
            IconButton(
              icon: const Icon(Icons.skip_previous, color: Colors.white, size: 40),
              onPressed: () {
                final newFreq = (provider.currentFmFrequency - 0.1).clamp(87.5, 108.0);
                provider.setFmFrequency(newFreq);
              },
            ),
            const Text(
              'Previous',
              style: TextStyle(color: Colors.white, fontSize: 12),
            ),
          ],
        ),

        // Mute
        Column(
          children: [
            IconButton(
              icon: const Icon(Icons.volume_off, color: Colors.white, size: 40),
              onPressed: () {
                provider.setVolume(0);
              },
            ),
            const Text(
              'Mute',
              style: TextStyle(color: Colors.white, fontSize: 12),
            ),
          ],
        ),

        // Next
        Column(
          children: [
            IconButton(
              icon: const Icon(Icons.skip_next, color: Colors.white, size: 40),
              onPressed: () {
                final newFreq = (provider.currentFmFrequency + 0.1).clamp(87.5, 108.0);
                provider.setFmFrequency(newFreq);
              },
            ),
            const Text(
              'Next',
              style: TextStyle(color: Colors.white, fontSize: 12),
            ),
          ],
        ),
      ],
    );
  }

  /// Presets (botones 1-10)
  Widget _buildPresets(BuildContext context, BluetoothProvider provider) {
    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            'Presets',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Fila 1-5
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: List.generate(5, (index) {
            final presetNum = index + 1;
            final preset = _getPresetByNumber(provider, presetNum);
            return _buildPresetButton(context, provider, presetNum, preset);
          }),
        ),

        const SizedBox(height: 12),

        // Fila 6-10
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: List.generate(5, (index) {
            final presetNum = index + 6;
            final preset = _getPresetByNumber(provider, presetNum);
            return _buildPresetButton(context, provider, presetNum, preset);
          }),
        ),
      ],
    );
  }

  /// Botón individual de preset
  Widget _buildPresetButton(BuildContext context, BluetoothProvider provider, int number, FmPreset? preset) {
    return GestureDetector(
      onTap: () {
        if (preset != null) {
          provider.tuneFmPreset(preset);
        } else {
          // Guardar frecuencia actual en este preset
          _saveToPreset(context, provider, number);
        }
      },
      onLongPress: preset != null ? () {
        _showPresetOptions(context, provider, preset);
      } : null,
      child: Container(
        width: 60,
        height: 60,
        decoration: BoxDecoration(
          color: Colors.grey[800],
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: preset != null ? Colors.deepOrange : Colors.grey[700]!,
            width: 2,
          ),
        ),
        child: Center(
          child: Text(
            '$number',
            style: TextStyle(
              color: preset != null ? Colors.white : Colors.grey[600],
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  /// Verifica si la frecuencia actual está en presets
  bool _isCurrentFrequencyPreset(BluetoothProvider provider) {
    return provider.fmPresets.any(
      (preset) => (preset.frequency - provider.currentFmFrequency).abs() < 0.05,
    );
  }

  /// Obtiene preset por número
  FmPreset? _getPresetByNumber(BluetoothProvider provider, int number) {
    try {
      return provider.fmPresets.firstWhere((p) => p.id == number);
    } catch (e) {
      return null;
    }
  }

  /// Toggle favorito
  void _toggleFavorite(BuildContext context, BluetoothProvider provider) {
    if (_isCurrentFrequencyPreset(provider)) {
      // Quitar de favoritos
      final preset = provider.fmPresets.firstWhere(
        (p) => (p.frequency - provider.currentFmFrequency).abs() < 0.05,
      );
      provider.deleteFmPreset(preset.id);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Removed from favorites')),
      );
    } else {
      // Agregar a favoritos
      _saveToNextAvailablePreset(context, provider);
    }
  }

  /// Guarda en el siguiente preset disponible
  void _saveToNextAvailablePreset(BuildContext context, BluetoothProvider provider) {
    for (int i = 1; i <= 10; i++) {
      if (_getPresetByNumber(provider, i) == null) {
        _saveToPreset(context, provider, i);
        return;
      }
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('All presets are full')),
    );
  }

  /// Guarda frecuencia actual en preset
  void _saveToPreset(BuildContext context, BluetoothProvider provider, int number) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Save Preset $number'),
        content: TextField(
          decoration: InputDecoration(
            labelText: 'Station name',
            hintText: '${provider.currentFmFrequency.toStringAsFixed(1)} FM',
          ),
          autofocus: true,
          onSubmitted: (name) {
            Navigator.pop(context);
            provider.addFmPreset(
              name.isEmpty ? '${provider.currentFmFrequency.toStringAsFixed(1)} FM' : name,
              provider.currentFmFrequency,
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              provider.addFmPreset(
                '${provider.currentFmFrequency.toStringAsFixed(1)} FM',
                provider.currentFmFrequency,
              );
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  /// Muestra opciones de preset
  void _showPresetOptions(BuildContext context, BluetoothProvider provider, FmPreset preset) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(preset.name),
        content: Text('${preset.frequency.toStringAsFixed(1)} FM'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              provider.deleteFmPreset(preset.id);
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  /// Maneja el slider circular
  void _handleCircularSlider(BuildContext context, BluetoothProvider provider, DragUpdateDetails details) {
    final RenderBox box = context.findRenderObject() as RenderBox;
    final center = Offset(box.size.width / 2, box.size.height / 2 + 20);
    final position = details.localPosition;

    // Calcular ángulo
    final angle = math.atan2(position.dy - center.dy, position.dx - center.dx);
    final normalizedAngle = (angle + math.pi * 2) % (math.pi * 2);

    // Convertir ángulo a frecuencia (87.5 - 108.0)
    final frequency = 87.5 + (normalizedAngle / (math.pi * 2)) * (108.0 - 87.5);
    final roundedFreq = (frequency * 10).round() / 10; // Redondear a 0.1

    provider.setFmFrequency(roundedFreq.clamp(87.5, 108.0));
  }
}

/// Painter para el dial circular de FM
class CircularDialPainter extends CustomPainter {
  final double frequency;

  CircularDialPainter({required this.frequency});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 10;

    // Círculo exterior (borde rojo)
    final circlePaint = Paint()
      ..color = Colors.red
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;

    canvas.drawCircle(center, radius, circlePaint);

    // Indicador de posición (punto blanco)
    final angle = ((frequency - 87.5) / (108.0 - 87.5)) * 2 * math.pi - math.pi / 2;
    final indicatorX = center.dx + radius * math.cos(angle);
    final indicatorY = center.dy + radius * math.sin(angle);

    final indicatorPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    canvas.drawCircle(Offset(indicatorX, indicatorY), 8, indicatorPaint);
  }

  @override
  bool shouldRepaint(CircularDialPainter oldDelegate) {
    return oldDelegate.frequency != frequency;
  }
}
