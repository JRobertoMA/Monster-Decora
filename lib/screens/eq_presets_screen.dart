import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/bluetooth_provider.dart';

/// Pantalla de presets de ecualizador (imitando la app original)
class EqPresetsScreen extends StatefulWidget {
  const EqPresetsScreen({super.key});

  @override
  State<EqPresetsScreen> createState() => _EqPresetsScreenState();
}

class _EqPresetsScreenState extends State<EqPresetsScreen> {
  final List<Map<String, dynamic>> _presets = [
    {'name': 'EQ-1 Flat', 'bars': [3, 3, 3, 3, 3, 3, 3, 3, 3, 3]},
    {'name': 'EQ-2 Jazz', 'bars': [2, 2, 3, 4, 4, 4, 3, 2, 2, 2]},
    {'name': 'EQ-3 Rock', 'bars': [4, 3, 2, 2, 3, 4, 4, 4, 4, 4]},
    {'name': 'EQ-4 Pop', 'bars': [3, 4, 4, 3, 2, 2, 3, 4, 4, 3]},
    {'name': 'EQ-5 Classic', 'bars': [4, 3, 2, 2, 2, 2, 2, 3, 4, 4]},
    {'name': 'EQ-6 Default', 'bars': [3, 3, 3, 3, 3, 3, 3, 3, 3, 3]},
  ];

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

        return Column(
          children: [
            const SizedBox(height: 20),

            // Título
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: const Text(
                'Presets',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            const SizedBox(height: 10),

            // Visualizador de ecualizador (barras naranjas)
            _buildEqVisualizer(_presets[provider.currentEqPreset]['bars']),

            const SizedBox(height: 30),

            // Lista de presets
            Expanded(
              child: ListView.builder(
                itemCount: _presets.length,
                itemBuilder: (context, index) {
                  return _buildPresetItem(index, _presets[index]);
                },
              ),
            ),

            const SizedBox(height: 10),
          ],
        );
      },
    );
  }

  /// Visualizador de ecualizador con barras
  Widget _buildEqVisualizer(List<int> bars) {
    return Container(
      height: 180,
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(bars.length, (index) {
          return _buildEqBar(bars[index]);
        }),
      ),
    );
  }

  /// Barra individual del ecualizador
  Widget _buildEqBar(int level) {
    // Cada nivel tiene 5 segmentos
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: List.generate(5, (index) {
        final segmentIndex = 4 - index; // De abajo hacia arriba
        final isActive = segmentIndex < level;

        return Container(
          width: 16,
          height: 28,
          margin: const EdgeInsets.only(bottom: 4),
          decoration: BoxDecoration(
            color: isActive ? Colors.deepOrange : Colors.grey[800],
            borderRadius: BorderRadius.circular(2),
          ),
        );
      }),
    );
  }

  /// Item de preset individual
  Widget _buildPresetItem(int index, Map<String, dynamic> preset) {
    return Consumer<BluetoothProvider>(
      builder: (context, provider, child) {
        final isSelected = provider.currentEqPreset == index;

        return GestureDetector(
          onTap: () {
            // Aplicar EQ preset al dispositivo
            _applyEqPreset(index);
          },
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(
              color: isSelected ? Colors.grey[700] : Colors.black,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              preset['name'],
              style: TextStyle(
                color: isSelected ? Colors.deepOrange : Colors.white,
                fontSize: 18,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
        );
      },
    );
  }

  /// Aplica preset de EQ al dispositivo
  void _applyEqPreset(int presetIndex) {
    final provider = context.read<BluetoothProvider>();
    provider.setEqPreset(presetIndex);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Applied ${_presets[presetIndex]['name']}'),
        duration: const Duration(milliseconds: 800),
      ),
    );
  }
}
