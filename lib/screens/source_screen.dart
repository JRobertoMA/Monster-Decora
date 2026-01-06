import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/bluetooth_provider.dart';

/// Pantalla de selección de fuente de audio (imitando la app original)
class SourceScreen extends StatelessWidget {
  const SourceScreen({super.key});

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

        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 20),

              // Título
              const Text(
                'Music On This Device',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 16),

              // Opciones de fuente
              _buildSourceOption(
                context,
                provider,
                icon: Icons.radio,
                label: 'Radio FM',
                color: Colors.deepOrange,
                onTap: () {
                  // Cambiar a modo Radio FM
                  provider.setModeRadio();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Switched to Radio FM mode'),
                      duration: Duration(seconds: 1),
                    ),
                  );
                },
              ),

              const SizedBox(height: 12),

              _buildSourceOption(
                context,
                provider,
                icon: Icons.bluetooth,
                label: 'Bluetooth',
                color: Colors.blue,
                onTap: () {
                  provider.setModeBluetooth();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Switched to Bluetooth mode')),
                  );
                },
              ),

              const SizedBox(height: 12),

              _buildSourceOption(
                context,
                provider,
                icon: Icons.cable,
                label: 'Aux In',
                color: Colors.grey,
                onTap: () {
                  provider.setModeAux();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Switched to AUX mode')),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  /// Opción de fuente individual
  Widget _buildSourceOption(
    BuildContext context,
    BluetoothProvider provider, {
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: Colors.grey[800],
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                ),
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.white),
          ],
        ),
      ),
    );
  }
}
