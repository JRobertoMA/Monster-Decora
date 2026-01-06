import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/bluetooth_provider.dart';
import 'scan_screen.dart';

/// Pantalla de splash que maneja la auto-conexión
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkConnection();
  }

  Future<void> _checkConnection() async {
    final provider = Provider.of<BluetoothProvider>(context, listen: false);

    // Esperar hasta 12 segundos para que init() complete la auto-conexión
    // El proceso de auto-reconnect puede tomar hasta 10 segundos
    for (int i = 0; i < 24; i++) {
      await Future.delayed(const Duration(milliseconds: 500));

      if (provider.connectedDevice != null) {
        // Se conectó exitosamente, ir a ScanScreen
        // El usuario puede usar el toggle para encender/standby antes de ir a HomeScreen
        if (mounted) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => const ScanScreen()),
          );
        }
        return;
      }
    }

    // No se conectó después de 12 segundos, ir a ScanScreen
    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const ScanScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Logo o ícono de la app
            Icon(
              Icons.radio,
              size: 100,
              color: Colors.deepOrange,
            ),
            const SizedBox(height: 24),
            const Text(
              'Monster Decora',
              style: TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 40),
            Consumer<BluetoothProvider>(
              builder: (context, provider, child) {
                return Column(
                  children: [
                    const CircularProgressIndicator(
                      color: Colors.deepOrange,
                    ),
                    const SizedBox(height: 20),
                    if (provider.connectionStatus.isNotEmpty)
                      Text(
                        provider.connectionStatus,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                        ),
                        textAlign: TextAlign.center,
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
