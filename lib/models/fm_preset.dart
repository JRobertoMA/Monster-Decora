/// Modelo para almacenar presets de Radio FM
class FmPreset {
  final int id;
  final String name;
  final double frequency;

  const FmPreset({
    required this.id,
    required this.name,
    required this.frequency,
  });

  /// Crea un preset desde JSON (para SharedPreferences)
  factory FmPreset.fromJson(Map<String, dynamic> json) {
    return FmPreset(
      id: json['id'] as int,
      name: json['name'] as String,
      frequency: json['frequency'] as double,
    );
  }

  /// Convierte el preset a JSON para guardarlo
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'frequency': frequency,
    };
  }

  /// Crea una copia del preset con valores modificados
  FmPreset copyWith({
    int? id,
    String? name,
    double? frequency,
  }) {
    return FmPreset(
      id: id ?? this.id,
      name: name ?? this.name,
      frequency: frequency ?? this.frequency,
    );
  }

  @override
  String toString() => 'FmPreset($id: $name @ ${frequency.toStringAsFixed(1)} FM)';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is FmPreset &&
        other.id == id &&
        other.name == name &&
        other.frequency == frequency;
  }

  @override
  int get hashCode => Object.hash(id, name, frequency);
}
