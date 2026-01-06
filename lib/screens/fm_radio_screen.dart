import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/bluetooth_provider.dart';
import '../models/fm_preset.dart';
import '../services/fm_presets_service.dart';

class FmRadioScreen extends StatefulWidget {
  const FmRadioScreen({super.key});

  @override
  State<FmRadioScreen> createState() => _FmRadioScreenState();
}

class _FmRadioScreenState extends State<FmRadioScreen> {
  final TextEditingController _presetNameController = TextEditingController();

  @override
  void dispose() {
    _presetNameController.dispose();
    super.dispose();
  }

  /// Muestra diálogo para guardar la frecuencia actual como preset
  void _showSavePresetDialog(BluetoothProvider provider) {
    _presetNameController.clear();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Guardar Preset'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Frecuencia: ${provider.currentFmFrequency.toStringAsFixed(1)} FM',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _presetNameController,
              decoration: const InputDecoration(
                labelText: 'Nombre del preset',
                hintText: 'Ej: Mi emisora favorita',
                border: OutlineInputBorder(),
              ),
              autofocus: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              final name = _presetNameController.text.trim();
              if (name.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Por favor ingresa un nombre')),
                );
                return;
              }

              if (provider.fmPresets.length >= FmPresetsService.maxPresets) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Máximo 10 presets permitidos'),
                  ),
                );
                Navigator.pop(context);
                return;
              }

              final success = await provider.saveCurrentAsPreset(name);
              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      success
                          ? 'Preset guardado exitosamente'
                          : 'Error al guardar preset',
                    ),
                  ),
                );
              }
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }

  /// Muestra diálogo de confirmación para eliminar un preset
  void _showDeletePresetDialog(BluetoothProvider provider, FmPreset preset) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar Preset'),
        content: Text('¿Eliminar "${preset.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              final success = await provider.deleteFmPreset(preset.id);
              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      success
                          ? 'Preset eliminado'
                          : 'Error al eliminar preset',
                    ),
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Radio FM'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      body: Consumer<BluetoothProvider>(
        builder: (context, provider, child) {
          if (provider.connectedDevice == null) {
            return const Center(
              child: Text('No hay dispositivo conectado'),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Display de frecuencia actual
                _buildFrequencyDisplay(provider),
                const SizedBox(height: 24),

                // Controles de frecuencia
                _buildFrequencyControls(provider),
                const SizedBox(height: 24),

                // Slider de frecuencia
                _buildFrequencySlider(provider),
                const SizedBox(height: 32),

                // Botón para guardar preset
                _buildSavePresetButton(provider),
                const SizedBox(height: 24),

                // Lista de presets
                _buildPresetsList(provider),
              ],
            ),
          );
        },
      ),
    );
  }

  /// Display grande con la frecuencia actual
  Widget _buildFrequencyDisplay(BluetoothProvider provider) {
    return Card(
      elevation: 8,
      color: Colors.deepPurple,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Icon(
              Icons.radio,
              size: 48,
              color: Colors.white,
            ),
            const SizedBox(height: 16),
            Text(
              provider.currentFmFrequency.toStringAsFixed(1),
              style: const TextStyle(
                fontSize: 64,
                fontWeight: FontWeight.bold,
                color: Colors.white,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
            const Text(
              'FM',
              style: TextStyle(
                fontSize: 24,
                color: Colors.white70,
                letterSpacing: 2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Botones para incrementar/decrementar frecuencia
  Widget _buildFrequencyControls(BluetoothProvider provider) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        // Botón -1.0 MHz
        ElevatedButton.icon(
          onPressed: () async {
            final newFreq = (provider.currentFmFrequency - 1.0).clamp(87.5, 108.0);
            await provider.setFmFrequency(newFreq);
          },
          icon: const Icon(Icons.fast_rewind),
          label: const Text('-1.0'),
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
        ),

        // Botón -0.1 MHz
        ElevatedButton.icon(
          onPressed: () => provider.fmFrequencyDown(),
          icon: const Icon(Icons.remove),
          label: const Text('-0.1'),
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          ),
        ),

        // Botón +0.1 MHz
        ElevatedButton.icon(
          onPressed: () => provider.fmFrequencyUp(),
          icon: const Icon(Icons.add),
          label: const Text('+0.1'),
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          ),
        ),

        // Botón +1.0 MHz
        ElevatedButton.icon(
          onPressed: () async {
            final newFreq = (provider.currentFmFrequency + 1.0).clamp(87.5, 108.0);
            await provider.setFmFrequency(newFreq);
          },
          icon: const Icon(Icons.fast_forward),
          label: const Text('+1.0'),
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
        ),
      ],
    );
  }

  /// Slider para ajuste fino de frecuencia
  Widget _buildFrequencySlider(BluetoothProvider provider) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Sintonización Fina',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Text('87.5'),
                Expanded(
                  child: Slider(
                    value: provider.currentFmFrequency,
                    min: 87.5,
                    max: 108.0,
                    divisions: 205, // (108.0 - 87.5) / 0.1 = 205 divisions
                    label: '${provider.currentFmFrequency.toStringAsFixed(1)} FM',
                    onChanged: (value) {
                      provider.setFmFrequency(value);
                    },
                  ),
                ),
                const Text('108.0'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Botón para guardar la frecuencia actual como preset
  Widget _buildSavePresetButton(BluetoothProvider provider) {
    final canSave = provider.fmPresets.length < FmPresetsService.maxPresets;

    return ElevatedButton.icon(
      onPressed: canSave ? () => _showSavePresetDialog(provider) : null,
      icon: const Icon(Icons.bookmark_add),
      label: Text(
        canSave
            ? 'Guardar Frecuencia Actual (${provider.fmPresets.length}/10)'
            : 'Máximo de presets alcanzado (10/10)',
      ),
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.all(16),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        disabledBackgroundColor: Colors.grey,
      ),
    );
  }

  /// Lista de presets guardados
  Widget _buildPresetsList(BluetoothProvider provider) {
    if (provider.fmPresets.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            children: [
              Icon(
                Icons.bookmark_border,
                size: 64,
                color: Colors.grey[400],
              ),
              const SizedBox(height: 16),
              Text(
                'No hay presets guardados',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Guarda tus emisoras favoritas para acceso rápido',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[500],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 8, bottom: 8),
          child: Text(
            'Presets Guardados (${provider.fmPresets.length})',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        ...provider.fmPresets.map((preset) => _buildPresetCard(provider, preset)),
      ],
    );
  }

  /// Card individual de preset
  Widget _buildPresetCard(BluetoothProvider provider, FmPreset preset) {
    final isCurrent = (provider.currentFmFrequency - preset.frequency).abs() < 0.05;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      color: isCurrent ? Colors.deepPurple.withOpacity(0.1) : null,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: isCurrent ? Colors.deepPurple : Colors.grey[300],
          foregroundColor: isCurrent ? Colors.white : Colors.black87,
          child: Text(
            preset.id.toString(),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        title: Text(
          preset.name,
          style: TextStyle(
            fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        subtitle: Text('${preset.frequency.toStringAsFixed(1)} FM'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isCurrent)
              const Padding(
                padding: EdgeInsets.only(right: 8),
                child: Icon(Icons.radio_button_checked, color: Colors.deepPurple),
              ),
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.red),
              onPressed: () => _showDeletePresetDialog(provider, preset),
              tooltip: 'Eliminar preset',
            ),
          ],
        ),
        onTap: () => provider.tuneFmPreset(preset),
      ),
    );
  }
}
