import 'package:flutter_test/flutter_test.dart';
import 'package:monster_zone_app/services/device_state.dart';

void main() {
  group('resolveDeviceState', () {
    test('caso real de luces: la app puso rojo, la bocina sigue informando azul -> rojo', () {
      // 21:14 la app envió C-2 (rojo); 21:20 al conectar la bocina informó C-3 (azul)
      const blueReported = '0,0,0,100,3,100';
      const redWritten = '2,100,0,100,0,0,0,100,0,0';
      expect(
        resolveDeviceState<String>(
          reported: blueReported,
          savedWritten: redWritten,
          savedReported: blueReported,
        ),
        redWritten,
      );
    });

    test('se cambió con los botones después -> vale lo que informa la bocina', () {
      expect(
        resolveDeviceState<String>(
          reported: '0,0,100,0,4,100', // C-4 verde desde los botones
          savedWritten: '2,100,0,100,0,0,0,100,0,0',
          savedReported: '0,0,0,100,3,100',
        ),
        '0,0,100,0,4,100',
      );
    });

    test('sin nada guardado -> lo informado', () {
      expect(resolveDeviceState<int>(reported: 7), 7);
    });
  });
}
