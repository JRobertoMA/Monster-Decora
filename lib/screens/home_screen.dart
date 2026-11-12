import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/bluetooth_provider.dart';
import 'radio_screen.dart';
import 'eq_presets_screen.dart';
import 'lighting_screen.dart';
import 'source_screen.dart';
import 'alarms_screen.dart';
import 'scan_screen.dart';
import 'debug_screen.dart';

/// Pantalla principal con navegación inferior (imitando la app original)
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 3; // Comenzar en Source

  final List<Widget> _screens = const [
    RadioScreen(),
    EqPresetsScreen(),
    LightingScreen(),
    SourceScreen(),
    AlarmsScreen(),
  ];

  Future<void> _handleBackPress() async {
    // Navegar a ScanScreen sin desconectar el dispositivo
    // Esto permite que el toggle de standby funcione correctamente
    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const ScanScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          _handleBackPress();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: _handleBackPress,
            tooltip: 'Back to devices',
          ),
          actions: [
            if (kDebugMode)
              IconButton(
                icon: const Icon(Icons.bug_report),
                tooltip: 'Diagnóstico BLE',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const DebugScreen()),
                ),
              ),
          ],
        ),
        body: Column(
          children: [
            // Contenido principal de la pantalla actual
            Expanded(
              child: _screens[_currentIndex],
            ),

            // Barra de volumen maestro (siempre visible)
            _buildMasterVolumeBar(context),

            // Barra de navegación inferior
            _buildBottomNavigationBar(context),
          ],
        ),
      ),
    );
  }

  /// Barra de volumen maestro (siempre visible en la parte inferior)
  Widget _buildMasterVolumeBar(BuildContext context) {
    return Consumer<BluetoothProvider>(
      builder: (context, provider, child) {
        if (provider.connectedDevice == null) {
          return const SizedBox.shrink();
        }

        final volume = provider.connectedDevice!.volume;

        return Container(
          color: Colors.grey[800],
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              const Text(
                'Master Volume',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: const Icon(Icons.volume_down, color: Colors.white, size: 20),
                onPressed: () {
                  final newVolume = (volume - 1).clamp(0, 32);
                  provider.setVolume(newVolume);
                },
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
              Expanded(
                child: Slider(
                  value: volume.toDouble(),
                  min: 0,
                  max: 32,
                  divisions: 32,
                  label: volume.toString(),
                  activeColor: Colors.deepOrange,
                  inactiveColor: Colors.grey[600],
                  onChanged: (value) {
                    // Solo actualiza la visualización, no envía el comando
                    provider.updateVolumeVisual(value.toInt());
                  },
                  onChangeEnd: (value) {
                    // Envía el comando solo cuando se suelta el slider
                    provider.setVolume(value.toInt());
                  },
                ),
              ),
              IconButton(
                icon: const Icon(Icons.volume_up, color: Colors.white, size: 20),
                onPressed: () {
                  final newVolume = (volume + 1).clamp(0, 32);
                  provider.setVolume(newVolume);
                },
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
        );
      },
    );
  }

  /// Barra de navegación inferior con 5 tabs
  Widget _buildBottomNavigationBar(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[850],
        border: Border(
          top: BorderSide(color: Colors.grey[700]!, width: 1),
        ),
      ),
      child: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        backgroundColor: Colors.grey[850],
        selectedItemColor: Colors.deepOrange,
        unselectedItemColor: Colors.grey[400],
        type: BottomNavigationBarType.fixed,
        selectedFontSize: 12,
        unselectedFontSize: 11,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.radio),
            label: 'Radio',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.equalizer),
            label: 'EQ Presets',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.lightbulb_outline),
            label: 'Lighting',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.music_note),
            label: 'Source',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.alarm),
            label: 'Alarms',
          ),
        ],
      ),
    );
  }
}
