// lib/models/bag_order.dart

class BagOrder {
  final String bagType;   // "20kg"
  final int quantity;

  BagOrder({required this.bagType, required this.quantity});

  double get totalWeight {
    final kg = int.tryParse(bagType.replaceAll('kg', '')) ?? 20;
    return kg * quantity.toDouble();
  }

  double get totalVolume {
    final Map<String, double> volumes = {
      "5kg": 0.015, "10kg": 0.028, "20kg": 0.055, "25kg": 0.068, "40kg": 0.110
    };
    return (volumes[bagType] ?? 0.060) * quantity;
  }

  Map<String, dynamic> toMap() => {"bagType": bagType, "quantity": quantity};

  factory BagOrder.fromMap(Map<String, dynamic> map) {
    return BagOrder(
      bagType: map['bagType'] ?? "20kg",
      quantity: map['quantity'] ?? 0,
    );
  }
}