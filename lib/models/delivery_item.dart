// lib/models/delivery_item.dart

import 'bag_order.dart';

class DeliveryItem {
  final String customerId;
  final List<BagOrder> bags;

  DeliveryItem({required this.customerId, required this.bags});

  double get totalWeight =>
      bags.fold(0, (sum, b) => sum + b.totalWeight);

  double get totalVolume =>
      bags.fold(0, (sum, b) => sum + b.totalVolume);

  Map<String, dynamic> toMap() {
    return {
      'customerId': customerId,
      'bags': bags.map((b) => b.toMap()).toList(),
    };
  }

  factory DeliveryItem.fromMap(Map<String, dynamic> map) {
    var list = (map['bags'] as List<dynamic>? ?? [])
        .map((e) => BagOrder.fromMap(e as Map<String, dynamic>))
        .toList();
    return DeliveryItem(customerId: map['customerId'], bags: list);
  }
}