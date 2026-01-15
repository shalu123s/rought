// lib/models/customer.dart

class Customer {
  final String id;
  final String name;
  final String phone;
  final String? address;
  final String? notes;
  final double lat;
  final double lng;

  Customer({
    required this.id,
    required this.name,
    required this.phone,
    this.address,
    this.notes,
    required this.lat,
    required this.lng,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'phone': phone,
      'address': address,
      'notes': notes,
      'lat': lat,
      'lng': lng,
    };
  }

  factory Customer.fromMap(String id, Map<String, dynamic> map) {
    return Customer(
      id: id,
      name: map['name'] ?? '',
      phone: map['phone'] ?? '',
      address: map['address'],
      notes: map['notes'],
      lat: map['lat']?.toDouble() ?? 0.0,
      lng: map['lng']?.toDouble() ?? 0.0,
    );
  }
}