// lib/models/bag_type.dart

class BagType {
  final String id;
  final String name;
  final int weightKg;
  final double volumeM3;
  final bool isActive;

  BagType({
    required this.id,
    required this.name,
    required this.weightKg,
    required this.volumeM3,
    this.isActive = true,
  });

  factory BagType.fromMap(String id, Map<String, dynamic> data) {
    return BagType(
      id: id,
      name: data['name'] ?? 'Unknown',
      weightKg: (data['weightKg'] ?? 20).toInt(),
      volumeM3: (data['volumeM3'] ?? 0.06).toDouble(),
      isActive: data['isActive'] ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'weightKg': weightKg,
      'volumeM3': volumeM3,
      'isActive': isActive,
    };
  }
}