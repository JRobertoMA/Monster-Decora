import 'package:flutter/material.dart';

/// Presets de luz de la bocina: el número es el que muestra la pantalla como
/// "C-n" y el que viaja en el byte 5 del comando/aviso de luces (D3).
/// Colores según el manual (MNDECORA-HZL, "Ambient Light").
class LightPreset {
  final int number;
  final String label;
  final Color color;

  const LightPreset(this.number, this.label, this.color);

  /// Byte 5 = 0: luces apagadas
  static const int off = 0;

  /// Byte 5 = 1: arcoíris (ciclo de colores)
  static const int cycle = 1;

  /// Byte 5 = 9: color libre enviado por la app
  static const int custom = 9;

  static const List<LightPreset> all = [
    LightPreset(1, 'Rainbow', Colors.purple),
    LightPreset(2, 'Red', Color(0xFFFF0000)),
    LightPreset(3, 'Blue', Color(0xFF0000FF)),
    LightPreset(4, 'Green', Color(0xFF00FF00)),
    LightPreset(5, 'Purple', Color(0xFFFF00FF)), // la bocina informa R+B al 100 %
    LightPreset(6, 'Yellow', Color(0xFFFFFF00)),
    LightPreset(7, 'Turquoise', Color(0xFF00FFFF)), // la bocina informa G+B al 100 %
    LightPreset(8, 'White', Color(0xFFFFFFFF)),
  ];

  static LightPreset? byNumber(int number) {
    for (final p in all) {
      if (p.number == number) return p;
    }
    return null;
  }

  /// Tono (0–360°) de un color en escala Monster 0–100.
  /// null si el color no tiene tono (apagado, gris o blanco).
  static double? hueOf(int r, int g, int b) {
    if (r <= 0 && g <= 0 && b <= 0) return null;
    final hsv = HSVColor.fromColor(Color.fromARGB(
      255,
      (r.clamp(0, 100) * 255 / 100).round(),
      (g.clamp(0, 100) * 255 / 100).round(),
      (b.clamp(0, 100) * 255 / 100).round(),
    ));
    if (hsv.saturation < 0.15) return null;
    return hsv.hue;
  }
}
