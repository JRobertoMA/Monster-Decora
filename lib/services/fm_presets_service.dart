import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/fm_preset.dart';

/// Servicio para gestionar presets de Radio FM
///
/// Permite guardar hasta 10 estaciones favoritas en almacenamiento local
class FmPresetsService {
  static const String _presetsKey = 'fm_presets';
  static const int maxPresets = 10;

  /// Carga los presets guardados
  Future<List<FmPreset>> loadPresets() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final presetsJson = prefs.getString(_presetsKey);

      if (presetsJson == null || presetsJson.isEmpty) {
        return _getDefaultPresets();
      }

      final List<dynamic> decoded = jsonDecode(presetsJson);
      return decoded
          .map((json) => FmPreset.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      // En caso de error, retornar presets por defecto
      return _getDefaultPresets();
    }
  }

  /// Guarda la lista de presets
  Future<bool> savePresets(List<FmPreset> presets) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final presetsJson = jsonEncode(presets.map((p) => p.toJson()).toList());
      return await prefs.setString(_presetsKey, presetsJson);
    } catch (e) {
      return false;
    }
  }

  /// Agrega un nuevo preset
  Future<bool> addPreset(String name, double frequency) async {
    final presets = await loadPresets();

    // Verificar que no exceda el máximo
    if (presets.length >= maxPresets) {
      return false;
    }

    // Generar nuevo ID
    final newId = presets.isEmpty ? 1 : (presets.map((p) => p.id).reduce((a, b) => a > b ? a : b) + 1);

    // Crear y agregar nuevo preset
    final newPreset = FmPreset(
      id: newId,
      name: name,
      frequency: frequency,
    );

    presets.add(newPreset);
    return await savePresets(presets);
  }

  /// Actualiza un preset existente
  Future<bool> updatePreset(int id, {String? name, double? frequency}) async {
    final presets = await loadPresets();
    final index = presets.indexWhere((p) => p.id == id);

    if (index == -1) return false;

    final updated = presets[index].copyWith(
      name: name,
      frequency: frequency,
    );

    presets[index] = updated;
    return await savePresets(presets);
  }

  /// Elimina un preset
  Future<bool> deletePreset(int id) async {
    final presets = await loadPresets();
    final initialLength = presets.length;

    presets.removeWhere((p) => p.id == id);

    // Solo guardar si realmente se eliminó algo
    if (presets.length < initialLength) {
      return await savePresets(presets);
    }

    return false;
  }

  /// Elimina todos los presets
  Future<bool> clearAllPresets() async {
    final prefs = await SharedPreferences.getInstance();
    return await prefs.remove(_presetsKey);
  }

  /// Reordena los presets
  Future<bool> reorderPresets(int oldIndex, int newIndex) async {
    final presets = await loadPresets();

    if (oldIndex < 0 || oldIndex >= presets.length ||
        newIndex < 0 || newIndex >= presets.length) {
      return false;
    }

    final preset = presets.removeAt(oldIndex);
    presets.insert(newIndex, preset);

    return await savePresets(presets);
  }

  /// Retorna presets por defecto (estaciones populares)
  List<FmPreset> _getDefaultPresets() {
    return [
      const FmPreset(id: 1, name: 'FM 88.5', frequency: 88.5),
      const FmPreset(id: 2, name: 'FM 90.0', frequency: 90.0),
      const FmPreset(id: 3, name: 'FM 95.0', frequency: 95.0),
    ];
  }
}
