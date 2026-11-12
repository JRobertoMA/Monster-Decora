import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/bluetooth_provider.dart';
import '../models/alarm.dart';

/// Pantalla de alarmas (2 slots disponibles)
class AlarmsScreen extends StatelessWidget {
  const AlarmsScreen({super.key});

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

              // Título
              const Text(
                'Alarms',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 10),

              // Botón de sincronización de hora
              _buildSyncTimeButton(context, provider),

              // Formato de la pantalla de la bocina (se aplica al sincronizar)
              _buildClockFormatSwitch(context, provider),

              const SizedBox(height: 20),

              // La bocina no permite leer sus alarmas, y cada guardado envía
              // los dos slots: un slot vacío aquí borra el de la bocina
              if (provider.alarm1 == null || provider.alarm2 == null) ...[
                _buildUnknownAlarmsWarning(),
                const SizedBox(height: 16),
              ],

              // Alarma Slot 1
              _buildAlarmCard(context, provider, 1),

              const SizedBox(height: 16),

              // Alarma Slot 2
              _buildAlarmCard(context, provider, 2),

              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  /// Aviso: la app no puede leer las alarmas que ya tiene la bocina
  Widget _buildUnknownAlarmsWarning() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.orange.withValues(alpha: 0.15),
        border: Border.all(color: Colors.orange),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, color: Colors.orange),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Alarms set with the speaker buttons appear here only if the '
              'app is connected at that moment. The speaker may have others '
              '(set from another phone or while the app was closed). '
              'Saving an alarm replaces both slots on the speaker.',
              style: TextStyle(color: Colors.white, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  /// Interruptor 12/24 h: la bocina no informa su formato, así que la app
  /// lo recuerda y lo aplica en cada sincronización
  Widget _buildClockFormatSwitch(BuildContext context, BluetoothProvider provider) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text(
          '24-hour display',
          style: TextStyle(color: Colors.white),
        ),
        subtitle: const Text(
          'Applied to the speaker each time the time is synced',
          style: TextStyle(color: Colors.white60, fontSize: 12),
        ),
        value: provider.clock24h,
        activeThumbColor: Colors.deepOrange,
        onChanged: (value) async {
          final success = await provider.setClock24h(value);
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  success
                      ? 'Clock set to ${value ? '24' : '12'}-hour display'
                      : 'Failed to sync time',
                ),
                duration: const Duration(seconds: 1),
                backgroundColor: success ? Colors.green : Colors.red,
              ),
            );
          }
        },
      ),
    );
  }

  /// Botón para sincronizar hora
  Widget _buildSyncTimeButton(BuildContext context, BluetoothProvider provider) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: ElevatedButton.icon(
        onPressed: () async {
          final success = await provider.syncTime();
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  success
                      ? 'Time synced successfully'
                      : 'Failed to sync time',
                ),
                duration: const Duration(seconds: 1),
                backgroundColor: success ? Colors.green : Colors.red,
              ),
            );
          }
        },
        icon: const Icon(Icons.sync),
        label: const Text('Sync Time'),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.deepOrange,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
        ),
      ),
    );
  }

  /// Tarjeta de alarma
  Widget _buildAlarmCard(BuildContext context, BluetoothProvider provider, int slot) {
    final alarm = provider.getAlarm(slot);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: alarm?.enabled == true ? Colors.deepOrange : Colors.grey[800]!,
          width: 2,
        ),
      ),
      child: Column(
        children: [
          // Header con título y switch
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.grey[850],
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(10),
                topRight: Radius.circular(10),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Alarm $slot',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (alarm != null)
                  Switch(
                    value: alarm.enabled,
                    activeThumbColor: Colors.deepOrange,
                    onChanged: (value) {
                      provider.toggleAlarm(slot);
                    },
                  ),
              ],
            ),
          ),

          // Contenido
          if (alarm == null)
            _buildEmptyAlarm(context, provider, slot)
          else
            _buildAlarmContent(context, provider, alarm),
        ],
      ),
    );
  }

  /// Contenido cuando no hay alarma configurada
  Widget _buildEmptyAlarm(BuildContext context, BluetoothProvider provider, int slot) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Icon(
            Icons.alarm_off,
            size: 48,
            color: Colors.grey[600],
          ),
          const SizedBox(height: 12),
          Text(
            'No alarm set',
            style: TextStyle(
              color: Colors.grey[500],
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () {
              _showAlarmEditor(context, provider, slot, null);
            },
            icon: const Icon(Icons.add),
            label: const Text('Set Alarm'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.deepOrange,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  /// Contenido cuando hay alarma configurada
  Widget _buildAlarmContent(BuildContext context, BluetoothProvider provider, Alarm alarm) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Hora grande
          Center(
            child: Text(
              alarm.formattedTime,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 48,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

          const SizedBox(height: 20),

          // Repetición
          _buildInfoRow(
            Icons.repeat,
            'Repeat',
            alarm.repeat.displayName,
          ),

          const SizedBox(height: 12),

          // Sonido
          _buildInfoRow(
            alarm.sound.icon,
            'Sound',
            alarm.sound.displayName,
          ),

          const SizedBox(height: 20),

          // Botones
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    _showAlarmEditor(context, provider, alarm.slot, alarm);
                  },
                  icon: const Icon(Icons.edit),
                  label: const Text('Edit'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    _confirmDelete(context, provider, alarm.slot);
                  },
                  icon: const Icon(Icons.delete),
                  label: const Text('Delete'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    side: const BorderSide(color: Colors.red),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Fila de información
  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, color: Colors.deepOrange, size: 20),
        const SizedBox(width: 12),
        Text(
          '$label:',
          style: TextStyle(
            color: Colors.grey[400],
            fontSize: 14,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  /// Muestra el editor de alarma
  void _showAlarmEditor(
    BuildContext context,
    BluetoothProvider provider,
    int slot,
    Alarm? existingAlarm,
  ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AlarmEditorScreen(
          slot: slot,
          alarm: existingAlarm,
        ),
      ),
    );
  }

  /// Confirma eliminación de alarma
  void _confirmDelete(BuildContext context, BluetoothProvider provider, int slot) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.grey[900],
        title: const Text(
          'Delete Alarm',
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          'Are you sure you want to delete this alarm?',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              final success = await provider.deleteAlarm(slot);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      success
                          ? 'Alarm deleted'
                          : 'Failed to delete alarm',
                    ),
                    duration: const Duration(seconds: 1),
                  ),
                );
              }
            },
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }
}

/// Pantalla de edición de alarma
class AlarmEditorScreen extends StatefulWidget {
  final int slot;
  final Alarm? alarm;

  const AlarmEditorScreen({
    super.key,
    required this.slot,
    this.alarm,
  });

  @override
  State<AlarmEditorScreen> createState() => _AlarmEditorScreenState();
}

class _AlarmEditorScreenState extends State<AlarmEditorScreen> {
  late TimeOfDay _time;
  late bool _isPM;
  late AlarmRepeat _repeat;
  late AlarmSound _sound;

  @override
  void initState() {
    super.initState();
    if (widget.alarm != null) {
      _time = widget.alarm!.time;
      _isPM = widget.alarm!.isPM;
      _repeat = widget.alarm!.repeat;
      _sound = widget.alarm!.sound;
    } else {
      final provider = Provider.of<BluetoothProvider>(context, listen: false);
      final defaultAlarm = provider.createDefaultAlarm(widget.slot);
      _time = defaultAlarm.time;
      _isPM = defaultAlarm.isPM;
      _repeat = defaultAlarm.repeat;
      _sound = defaultAlarm.sound;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text('${widget.alarm == null ? 'Set' : 'Edit'} Alarm ${widget.slot}'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Selector de hora
            _buildTimePicker(),

            const SizedBox(height: 24),

            // Selector de repetición
            _buildRepeatSelector(),

            const SizedBox(height: 24),

            // Selector de sonido
            _buildSoundSelector(),

            const SizedBox(height: 32),

            // Botón guardar
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _saveAlarm,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepOrange,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Text(
                  'Save Alarm',
                  style: TextStyle(fontSize: 18),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimePicker() {
    return Card(
      color: Colors.grey[900],
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Time',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Selector de hora
                _buildTimeComponent(
                  _time.hourOfPeriod == 0 ? 12 : _time.hourOfPeriod,
                  (value) {
                    setState(() {
                      int hour = value;
                      if (hour == 12) hour = 0;
                      _time = TimeOfDay(
                        hour: _isPM ? hour + 12 : hour,
                        minute: _time.minute,
                      );
                    });
                  },
                  1,
                  12,
                ),
                const Text(
                  ':',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 48,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                // Selector de minutos
                _buildTimeComponent(
                  _time.minute,
                  (value) {
                    setState(() {
                      _time = TimeOfDay(
                        hour: _time.hour,
                        minute: value,
                      );
                    });
                  },
                  0,
                  59,
                ),
                const SizedBox(width: 20),
                // Selector AM/PM
                Column(
                  children: [
                    _buildAMPMButton('AM', !_isPM),
                    const SizedBox(height: 8),
                    _buildAMPMButton('PM', _isPM),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeComponent(int value, Function(int) onChanged, int min, int max) {
    return Column(
      children: [
        IconButton(
          onPressed: () {
            int newValue = value + 1;
            if (newValue > max) newValue = min;
            onChanged(newValue);
          },
          icon: const Icon(Icons.arrow_drop_up, color: Colors.white, size: 32),
        ),
        Container(
          width: 80,
          alignment: Alignment.center,
          child: Text(
            value.toString().padLeft(2, '0'),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 48,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        IconButton(
          onPressed: () {
            int newValue = value - 1;
            if (newValue < min) newValue = max;
            onChanged(newValue);
          },
          icon: const Icon(Icons.arrow_drop_down, color: Colors.white, size: 32),
        ),
      ],
    );
  }

  Widget _buildAMPMButton(String label, bool isSelected) {
    return GestureDetector(
      onTap: () {
        setState(() {
          _isPM = label == 'PM';
          // Actualizar la hora
          int hour = _time.hourOfPeriod;
          if (hour == 0) hour = 12;
          if (_isPM && hour < 12) {
            hour += 12;
          } else if (!_isPM && hour >= 12) {
            hour -= 12;
          }
          _time = TimeOfDay(hour: hour, minute: _time.minute);
        });
      },
      child: Container(
        width: 50,
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? Colors.deepOrange : Colors.grey[800],
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildRepeatSelector() {
    return Card(
      color: Colors.grey[900],
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Repeat',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            RadioGroup<AlarmRepeat>(
              groupValue: _repeat,
              onChanged: (value) {
                if (value == null) return;
                setState(() {
                  _repeat = value;
                });
              },
              child: Column(
                children: AlarmRepeat.values.map((repeat) {
                  return RadioListTile<AlarmRepeat>(
                    title: Text(
                      repeat.displayName,
                      style: const TextStyle(color: Colors.white),
                    ),
                    value: repeat,
                    activeColor: Colors.deepOrange,
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSoundSelector() {
    return Card(
      color: Colors.grey[900],
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Sound',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            RadioGroup<AlarmSound>(
              groupValue: _sound,
              onChanged: (value) {
                if (value == null) return;
                setState(() {
                  _sound = value;
                });
              },
              child: Column(
                children: AlarmSound.values.map((sound) {
                  return RadioListTile<AlarmSound>(
                    title: Row(
                      children: [
                        Icon(sound.icon, color: Colors.deepOrange, size: 20),
                        const SizedBox(width: 12),
                        Text(
                          sound.displayName,
                          style: const TextStyle(color: Colors.white),
                        ),
                      ],
                    ),
                    value: sound,
                    activeColor: Colors.deepOrange,
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _saveAlarm() async {
    final provider = Provider.of<BluetoothProvider>(context, listen: false);

    final alarm = Alarm(
      slot: widget.slot,
      time: _time,
      isPM: _isPM,
      repeat: _repeat,
      sound: _sound,
      enabled: true,
    );

    final success = await provider.setAlarm(alarm);

    if (mounted) {
      if (success) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Alarm saved successfully'),
            duration: Duration(seconds: 1),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to save alarm'),
            duration: Duration(seconds: 2),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}
