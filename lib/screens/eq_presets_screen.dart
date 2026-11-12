import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/bluetooth_provider.dart';
import '../services/ble_uuids.dart';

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

  /// Valor mostrado mientras se arrastra un control (null = usar el de la bocina)
  int? _dragBass;
  int? _dragTreble;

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

            const SizedBox(height: 16),

            // Bass y treble (byte de tono del EQ)
            _buildToneSlider(
              label: 'Bass',
              value: _dragBass ?? provider.eqBass,
              onChanged: (v) => setState(() => _dragBass = v),
              onChangeEnd: (v) {
                setState(() => _dragBass = null);
                provider.setEqBass(v);
              },
            ),
            _buildToneSlider(
              label: 'Treble',
              value: _dragTreble ?? provider.eqTreble,
              onChanged: (v) => setState(() => _dragTreble = v),
              onChangeEnd: (v) {
                setState(() => _dragTreble = null);
                provider.setEqTreble(v);
              },
            ),

            const SizedBox(height: 8),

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

  /// Control deslizante de −6 a +6 para bass o treble
  Widget _buildToneSlider({
    required String label,
    required int value,
    required ValueChanged<int> onChanged,
    required ValueChanged<int> onChangeEnd,
  }) {
    final text = value > 0 ? '+$value' : '$value';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        children: [
          SizedBox(
            width: 56,
            child: Text(label, style: const TextStyle(color: Colors.white)),
          ),
          Expanded(
            child: Slider(
              value: value.toDouble(),
              min: BleUuids.eqToneMin.toDouble(),
              max: BleUuids.eqToneMax.toDouble(),
              divisions: BleUuids.eqToneMax - BleUuids.eqToneMin,
              label: text,
              activeColor: Colors.deepOrange,
              onChanged: (v) => onChanged(v.round()),
              onChangeEnd: (v) => onChangeEnd(v.round()),
            ),
          ),
          SizedBox(
            width: 32,
            child: Text(
              text,
              textAlign: TextAlign.right,
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  /// Visualizador de ecualizador con barras
  Widget _buildEqVisualizer(List<int> bars) {
    return Container(
      height: 150,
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
          height: 22,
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
