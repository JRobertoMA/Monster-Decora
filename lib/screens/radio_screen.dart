import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/bluetooth_provider.dart';
import '../models/fm_preset.dart';

/// Pantalla de Radio FM rediseñada con mejor UX
class RadioScreen extends StatefulWidget {
  const RadioScreen({super.key});

  @override
  State<RadioScreen> createState() => _RadioScreenState();
}

class _RadioScreenState extends State<RadioScreen> {
  bool _isMuted = false;
  int _volumeBeforeMute = 16;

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
              // Parte superior fija (sin scroll)
              Column(
                children: [
                  const SizedBox(height: 20),

                  // Display grande de frecuencia
                  _buildFrequencyDisplay(provider),

                  const SizedBox(height: 20),

                  // Slider horizontal de frecuencia (más fácil de usar)
                  _buildFrequencySlider(provider),

                  const SizedBox(height: 16),

                  // Botones de ajuste fino
                  _buildFineControls(provider),

                  const SizedBox(height: 16),

                  // Controles (Previous, Mute, Next)
                  _buildNavigationControls(provider),

                  const SizedBox(height: 12),
                ],
              ),

              // Lista de presets con scroll (más pequeña)
              _buildPresetsSection(provider),
            ],
          ),
        );
      },
    );
  }

  /// Display grande de frecuencia
  Widget _buildFrequencyDisplay(BluetoothProvider provider) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.deepPurple.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.radio,
            size: 40,
            color: Colors.white,
          ),
          const SizedBox(height: 12),
          Text(
            provider.currentFmFrequency.toStringAsFixed(1),
            style: const TextStyle(
              fontSize: 56,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const Text(
            'FM MHz',
            style: TextStyle(
              fontSize: 18,
              color: Colors.white70,
              letterSpacing: 2,
            ),
          ),
        ],
      ),
    );
  }

  /// Slider horizontal de frecuencia
  Widget _buildFrequencySlider(BluetoothProvider provider) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '87.5',
                style: TextStyle(color: Colors.grey[400], fontSize: 14),
              ),
              Text(
                '97.8',
                style: TextStyle(color: Colors.grey[400], fontSize: 14),
              ),
              Text(
                '108.0',
                style: TextStyle(color: Colors.grey[400], fontSize: 14),
              ),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 6.0,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 12.0),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 24.0),
              activeTrackColor: Colors.deepOrange,
              inactiveTrackColor: Colors.grey[700],
              thumbColor: Colors.white,
              overlayColor: Colors.deepOrange.withValues(alpha: 0.3),
            ),
            child: Slider(
              value: provider.currentFmFrequency,
              min: 87.5,
              max: 108.0,
              divisions: 205, // (108.0 - 87.5) / 0.1 = 205 divisiones
              label: '${provider.currentFmFrequency.toStringAsFixed(1)} FM',
              onChanged: (value) {
                // Solo actualiza la visualización, no envía el comando
                provider.updateFmFrequencyVisual(value);
              },
              onChangeEnd: (value) {
                // Envía el comando solo cuando se suelta el slider
                provider.setFmFrequency(value);
              },
            ),
          ),
        ],
      ),
    );
  }

  /// Botones de ajuste fino
  Widget _buildFineControls(BluetoothProvider provider) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // -1.0
        _buildControlButton(
          icon: Icons.fast_rewind,
          label: '-1.0',
          onPressed: () {
            final newFreq = (provider.currentFmFrequency - 1.0).clamp(87.5, 108.0);
            provider.setFmFrequency(newFreq);
          },
        ),
        const SizedBox(width: 12),

        // -0.1
        _buildControlButton(
          icon: Icons.remove,
          label: '-0.1',
          onPressed: () => provider.fmFrequencyDown(),
        ),
        const SizedBox(width: 12),

        // +0.1
        _buildControlButton(
          icon: Icons.add,
          label: '+0.1',
          onPressed: () => provider.fmFrequencyUp(),
        ),
        const SizedBox(width: 12),

        // +1.0
        _buildControlButton(
          icon: Icons.fast_forward,
          label: '+1.0',
          onPressed: () {
            final newFreq = (provider.currentFmFrequency + 1.0).clamp(87.5, 108.0);
            provider.setFmFrequency(newFreq);
          },
        ),
      ],
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
  }) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.grey[800],
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 20),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }

  /// Controles de navegación
  Widget _buildNavigationControls(BluetoothProvider provider) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        // Previous (seek down)
        IconButton(
          icon: const Icon(Icons.skip_previous, size: 36),
          color: Colors.white,
          onPressed: () {
            final newFreq = (provider.currentFmFrequency - 0.1).clamp(87.5, 108.0);
            provider.setFmFrequency(newFreq);
          },
        ),

        // Mute/Unmute toggle
        IconButton(
          icon: Icon(
            _isMuted ? Icons.volume_off : Icons.volume_up,
            size: 36,
          ),
          color: _isMuted ? Colors.red : Colors.white,
          onPressed: () {
            setState(() {
              if (_isMuted) {
                // Unmute: restaurar volumen anterior
                provider.setVolume(_volumeBeforeMute);
                _isMuted = false;
              } else {
                // Mute: guardar volumen actual y poner en 0
                _volumeBeforeMute = provider.connectedDevice?.volume ?? 16;
                provider.setVolume(0);
                _isMuted = true;
              }
            });
          },
        ),

        // Next (seek up)
        IconButton(
          icon: const Icon(Icons.skip_next, size: 36),
          color: Colors.white,
          onPressed: () {
            final newFreq = (provider.currentFmFrequency + 0.1).clamp(87.5, 108.0);
            provider.setFmFrequency(newFreq);
          },
        ),
      ],
    );
  }

  /// Sección de presets con nombres
  Widget _buildPresetsSection(BluetoothProvider provider) {
    if (provider.fmPresets.isEmpty) {
      return Container(
        height: 200,
        alignment: Alignment.center,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.bookmark_border, size: 64, color: Colors.grey[600]),
            const SizedBox(height: 16),
            Text(
              'No presets saved',
              style: TextStyle(color: Colors.grey[600], fontSize: 16),
            ),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              onPressed: () => _showSavePresetDialog(provider),
              icon: const Icon(Icons.add),
              label: const Text('Save Current Frequency'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepOrange,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Saved Stations',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (provider.fmPresets.length < 10)
                  IconButton(
                    icon: const Icon(Icons.add_circle, color: Colors.deepOrange),
                    onPressed: () => _showSavePresetDialog(provider),
                    tooltip: 'Save current frequency',
                  ),
              ],
            ),
          ),
          // ListView con scroll propio
          ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: provider.fmPresets.length,
              itemBuilder: (context, index) {
                final preset = provider.fmPresets[index];
                final isCurrent =
                    (preset.frequency - provider.currentFmFrequency).abs() < 0.05;

                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  color: isCurrent ? Colors.deepOrange.withValues(alpha: 0.2) : Colors.grey[850],
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: isCurrent ? Colors.deepOrange : Colors.grey[700],
                      child: Text(
                        '${index + 1}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    title: Text(
                      preset.name,
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                    subtitle: Text(
                      '${preset.frequency.toStringAsFixed(1)} MHz',
                      style: TextStyle(
                        color: isCurrent ? Colors.deepOrange[200] : Colors.grey[400],
                      ),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isCurrent)
                          const Padding(
                            padding: EdgeInsets.only(right: 8),
                            child: Icon(Icons.radio_button_checked,
                                color: Colors.deepOrange),
                          ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () => _showDeleteDialog(provider, preset),
                        ),
                      ],
                    ),
                    onTap: () => provider.tuneFmPreset(preset),
                  ),
                );
              },
            ),
        ],
    );
  }

  /// Diálogo para guardar preset
  void _showSavePresetDialog(BluetoothProvider provider) {
    final TextEditingController controller = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Save Station'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Frequency: ${provider.currentFmFrequency.toStringAsFixed(1)} MHz',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              decoration: const InputDecoration(
                labelText: 'Station Name',
                hintText: 'e.g., Rock FM, News Radio',
                border: OutlineInputBorder(),
              ),
              autofocus: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final name = controller.text.trim();
              if (name.isEmpty) {
                provider.saveCurrentAsPreset(
                  '${provider.currentFmFrequency.toStringAsFixed(1)} FM',
                );
              } else {
                provider.saveCurrentAsPreset(name);
              }
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.deepOrange,
              foregroundColor: Colors.white,
            ),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  /// Diálogo para eliminar preset
  void _showDeleteDialog(BluetoothProvider provider, FmPreset preset) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Station'),
        content: Text('Delete "${preset.name}"?'),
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
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
