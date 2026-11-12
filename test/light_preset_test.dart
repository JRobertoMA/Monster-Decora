import 'package:flutter_test/flutter_test.dart';
import 'package:monster_zone_app/models/light_preset.dart';

void main() {
  test('los 8 presets "C-n" siguen el manual', () {
    expect(
      LightPreset.all.map((p) => '${p.number} ${p.label}').toList(),
      [
        '1 Rainbow', '2 Red', '3 Blue', '4 Green',
        '5 Purple', '6 Yellow', '7 Turquoise', '8 White',
      ],
    );
    expect(LightPreset.byNumber(3)!.label, 'Blue');
    expect(LightPreset.byNumber(9), isNull); // 9 = color libre de la app
  });

  group('hueOf (escala Monster 0–100)', () {
    test('colores primarios', () {
      expect(LightPreset.hueOf(100, 0, 0), closeTo(0, 0.5)); // rojo
      expect(LightPreset.hueOf(0, 100, 0), closeTo(120, 0.5)); // verde
      expect(LightPreset.hueOf(0, 0, 100), closeTo(240, 0.5)); // azul (C-3 visto en la bocina)
      expect(LightPreset.hueOf(100, 100, 0), closeTo(60, 0.5)); // amarillo
    });

    test('el brillo no cambia el tono (rojo al 49 % = 00 31 00 00)', () {
      expect(LightPreset.hueOf(49, 0, 0), closeTo(0, 0.5));
    });

    test('sin tono: apagado, blanco o gris', () {
      expect(LightPreset.hueOf(0, 0, 0), isNull);
      expect(LightPreset.hueOf(100, 100, 100), isNull);
      expect(LightPreset.hueOf(50, 50, 50), isNull);
    });
  });
}
