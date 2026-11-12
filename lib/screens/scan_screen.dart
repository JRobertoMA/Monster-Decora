import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:permission_handler/permission_handler.dart';
import '../providers/bluetooth_provider.dart';
import '../models/monster_device.dart';
import 'home_screen.dart';

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  @override
  void initState() {
    super.initState();
    _checkPermissions();
  }

  Future<void> _checkPermissions() async {
    final bluetoothScan = await Permission.bluetoothScan.request();
    final bluetoothConnect = await Permission.bluetoothConnect.request();
    final location = await Permission.location.request();

    if (bluetoothScan.isDenied ||
        bluetoothConnect.isDenied ||
        location.isDenied) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Se requieren permisos de Bluetooth y ubicación'),
          ),
        );
      }
    }
  }

  Future<void> _connectToDevice(
      BuildContext context, MonsterDevice device) async {
    final provider = Provider.of<BluetoothProvider>(context, listen: false);

    // Mostrar diálogo con estado de conexión
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Consumer<BluetoothProvider>(
        builder: (context, provider, child) {
          return AlertDialog(
            backgroundColor: Colors.grey[900],
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(
                  color: Colors.deepOrange,
                ),
                const SizedBox(height: 20),
                Text(
                  provider.connectionStatus,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        },
      ),
    );

    final success = await provider.connectToDevice(device);

    if (context.mounted) {
      Navigator.pop(context); // Cerrar diálogo de progreso

      if (success) {
        // Mostrar toast de éxito
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Connected to ${device.name}'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );

        // Navegar a la pantalla principal
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => const HomeScreen(),
          ),
        );
      } else {
        // Mostrar toast de error
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(provider.connectionStatus),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false, // Quitar flecha de back
        title: const Text('Monster Zone'),
        centerTitle: true,
      ),
      body: Consumer<BluetoothProvider>(
        builder: (context, provider, child) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Título "Grouped Speakers"
              const Padding(
                padding: EdgeInsets.all(16.0),
                child: Text(
                  'Grouped Speakers',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              if (!provider.isBluetoothOn)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.orange.withValues(alpha: 0.2),
                      border: Border.all(color: Colors.orange),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.warning, color: Colors.orange),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Bluetooth is off. Please turn it on.',
                            style: TextStyle(color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              const SizedBox(height: 8),

              if (provider.isScanning)
                const Padding(
                  padding: EdgeInsets.all(16.0),
                  child: LinearProgressIndicator(
                    color: Colors.deepOrange,
                    backgroundColor: Colors.grey,
                  ),
                ),

              // Lista de dispositivos
              Expanded(
                child: provider.devices.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.bluetooth_searching,
                              size: 80,
                              color: Colors.grey,
                            ),
                            const SizedBox(height: 20),
                            const Text(
                              'No devices found',
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.grey,
                              ),
                            ),
                            const SizedBox(height: 20),
                            ElevatedButton.icon(
                              onPressed: provider.isScanning
                                  ? null
                                  : () => provider.startScan(),
                              icon: const Icon(Icons.search),
                              label: const Text('Scan for Devices'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.deepOrange,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 32,
                                  vertical: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        itemCount: provider.devices.length,
                        itemBuilder: (context, index) {
                          final device = provider.devices[index];
                          return _buildDeviceCard(context, provider, device);
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// Card de dispositivo (imitando la app original)
  Widget _buildDeviceCard(
      BuildContext context, BluetoothProvider provider, MonsterDevice device) {
    // Usar el connectedDevice si este es el dispositivo conectado
    final actualDevice = (provider.connectedDevice != null &&
                         provider.connectedDevice!.id == device.id)
        ? provider.connectedDevice!
        : device;

    return GestureDetector(
      onTap: () async {
        if (actualDevice.isConnected) {
          // Si ya está conectado pero en standby, encenderlo primero
          if (!actualDevice.isPowerOn) {
            await provider.powerOn();
          }
          // Luego navegar a HomeScreen (verificar mounted antes de usar context)
          if (context.mounted) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const HomeScreen(),
              ),
            );
          }
        } else {
          // Si no está conectado, conectar
          _connectToDevice(context, actualDevice);
        }
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.grey[800],
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Nombre del dispositivo con ícono
          Row(
            children: [
              Image.asset(
                'assets/speaker_icon.png',
                width: 40,
                height: 40,
                errorBuilder: (context, error, stackTrace) {
                  return const Icon(Icons.speaker, color: Colors.white, size: 40);
                },
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      actualDevice.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Slider de volumen y toggle de Standby
          Row(
            children: [
              const Icon(Icons.volume_down, color: Colors.white, size: 20),
              Expanded(
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    valueIndicatorColor: Colors.deepOrange,
                    valueIndicatorTextStyle: const TextStyle(
                      color: Colors.black,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                    showValueIndicator: ShowValueIndicator.onlyForDiscrete,
                  ),
                  child: Slider(
                    value: actualDevice.volume.toDouble().clamp(0.0, 32.0),
                    min: 0,
                    max: 32,
                    divisions: 32,
                    label: '${actualDevice.volume}',
                    activeColor: Colors.white,
                    inactiveColor: Colors.grey[600],
                    onChanged: (value) {
                      provider.updateVolumeVisual(value.toInt());
                    },
                    onChangeEnd: (value) {
                      provider.setVolume(value.toInt());
                    },
                  ),
                ),
              ),
              const Icon(Icons.volume_up, color: Colors.white, size: 20),
              const SizedBox(width: 20),

              // Standby/On toggle
              Column(
                children: [
                  const Text(
                    'Standby/On',
                    style: TextStyle(color: Colors.white, fontSize: 12),
                  ),
                  const SizedBox(height: 4),
                  GestureDetector(
                    onTap: () {
                      if (actualDevice.isConnected) {
                        // Toggle power: si está encendido → standby, si está en standby → power on
                        provider.togglePower();
                      } else {
                        _connectToDevice(context, actualDevice);
                      }
                    },
                    child: Container(
                      width: 50,
                      height: 30,
                      decoration: BoxDecoration(
                        // Verde si está conectado Y encendido, gris si está en standby o desconectado
                        color: (actualDevice.isConnected && actualDevice.isPowerOn)
                            ? Colors.green
                            : Colors.grey[600],
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: Align(
                        alignment: (actualDevice.isConnected && actualDevice.isPowerOn)
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          width: 24,
                          height: 24,
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
        ),
      ),
    );
  }
}
