import 'package:flutter_test/flutter_test.dart';
import 'package:monster_zone_app/services/monster_zone_controller.dart';

void main() {
  test('el volumen máximo del dispositivo es 32', () {
    expect(MonsterZoneController.maxVolume, 32);
  });

  group('percentToVolume', () {
    test('mapea 0–100 a 0–32', () {
      expect(MonsterZoneController.percentToVolume(0), 0);
      expect(MonsterZoneController.percentToVolume(50), 16);
      expect(MonsterZoneController.percentToVolume(100), 32);
    });

    test('recorta valores fuera de rango', () {
      expect(MonsterZoneController.percentToVolume(-5), 0);
      expect(MonsterZoneController.percentToVolume(150), 32);
    });
  });

  group('volumeToPercent', () {
    test('mapea 0–32 a 0–100', () {
      expect(MonsterZoneController.volumeToPercent(0), 0);
      expect(MonsterZoneController.volumeToPercent(16), 50);
      expect(MonsterZoneController.volumeToPercent(32), 100);
    });

    test('recorta valores fuera de rango', () {
      expect(MonsterZoneController.volumeToPercent(-1), 0);
      expect(MonsterZoneController.volumeToPercent(40), 100);
    });
  });
}
