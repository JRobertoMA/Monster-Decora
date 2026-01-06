import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'dart:async';

/// Pantalla de reloj y alarmas (imitando la app original)
class ClockScreen extends StatefulWidget {
  const ClockScreen({super.key});

  @override
  State<ClockScreen> createState() => _ClockScreenState();
}

class _ClockScreenState extends State<ClockScreen> {
  late Timer _timer;
  DateTime _currentTime = DateTime.now();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        _currentTime = DateTime.now();
      });
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        children: [
          const SizedBox(height: 30),

          // Reloj actual
          _buildCurrentTime(),

          const SizedBox(height: 10),

          // Fecha actual
          _buildCurrentDate(),

          const SizedBox(height: 20),

          // Botón de sincronización
          _buildSyncButton(),

          const SizedBox(height: 30),

          // Sección de alarmas del dispositivo
          _buildDeviceAlarmsSection(),

          const SizedBox(height: 20),

          // Sección de alarmas de la app
          _buildAppAlarmsSection(),

          const SizedBox(height: 20),
        ],
      ),
    );
  }

  /// Reloj actual (grande, naranja)
  Widget _buildCurrentTime() {
    final timeFormat = DateFormat('HH:mm');
    final amPm = DateFormat('a').format(_currentTime);

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              timeFormat.format(_currentTime),
              style: const TextStyle(
                color: Colors.deepOrange,
                fontSize: 72,
                fontWeight: FontWeight.bold,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                amPm.toUpperCase(),
                style: const TextStyle(
                  color: Colors.deepOrange,
                  fontSize: 24,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// Fecha actual
  Widget _buildCurrentDate() {
    final dateFormat = DateFormat('MM/dd/yyyy');
    return Text(
      dateFormat.format(_currentTime),
      style: const TextStyle(
        color: Colors.white,
        fontSize: 18,
      ),
    );
  }

  /// Botón de sincronización
  Widget _buildSyncButton() {
    return ElevatedButton.icon(
      onPressed: () {
        // Sincronizar reloj con el dispositivo
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Clock synced with device')),
        );
      },
      icon: const Icon(Icons.sync),
      label: const Text('Sync'),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
      ),
    );
  }

  /// Sección de alarmas del dispositivo
  Widget _buildDeviceAlarmsSection() {
    return Container(
      color: Colors.black,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            color: Colors.grey[900],
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: const Text(
              'Device Alarm',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          _buildAlarmItem(true, '12:00', 'AM/PM', 'Sound 1'),
          _buildAlarmItem(false, '05:00', 'AM/PM', 'Sound 1'),
        ],
      ),
    );
  }

  /// Sección de alarmas de la app
  Widget _buildAppAlarmsSection() {
    return Container(
      color: Colors.black,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            color: Colors.grey[900],
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: const Text(
              'App Alarm',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          _buildAlarmItem(false, '12:00', 'AM/PM', 'Sound 1'),
          _buildAlarmItem(false, '12:00', 'AM/PM', 'Sound 1'),
          _buildAlarmItem(false, '12:00', 'AM/PM', 'Sound 1'),
          _buildAlarmItem(false, '12:00', 'AM/PM', 'Sound 1'),
        ],
      ),
    );
  }

  /// Item de alarma individual
  Widget _buildAlarmItem(bool enabled, String time, String period, String sound) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.grey[800],
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        children: [
          // Radio button / Toggle
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
              color: enabled ? Colors.white : Colors.transparent,
            ),
          ),

          const SizedBox(width: 12),

          // Toggle switch
          Container(
            width: 50,
            height: 24,
            decoration: BoxDecoration(
              color: enabled ? Colors.green : Colors.grey[600],
              borderRadius: BorderRadius.circular(12),
            ),
            child: Align(
              alignment: enabled ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                width: 20,
                height: 20,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),

          const SizedBox(width: 12),

          // Ícono de alarma
          const Icon(Icons.alarm, color: Colors.white, size: 24),

          const SizedBox(width: 16),

          // Hora
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      time,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      period,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const Text(
                  'Once',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),

          // Sonido
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                sound,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                ),
              ),
            ],
          ),

          const SizedBox(width: 8),

          // Flecha
          const Icon(Icons.chevron_right, color: Colors.white, size: 24),
        ],
      ),
    );
  }
}
