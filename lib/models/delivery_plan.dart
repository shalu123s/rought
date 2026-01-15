// lib/models/delivery_plan.dart

import 'delivery_item.dart';
import '../models/customer.dart';

class DeliveryPlan {
  final DateTime date;
  final List<DeliveryItem> items;

  /// All trips: each inner list is the ordered customers for one trip
  final List<List<Customer>> trips;

  /// How many trips are required based on capacity
  final int requiredTrips;

  /// Whether the plan requires returning to warehouse between trips
  final bool isMultiTrip;

  /// Whether multiple vehicles are used (future feature)
  final bool isMultiVan;

  /// URL of the generated PDF delivery sheet (optional)
  final String? pdfUrl;

  DeliveryPlan({
    required this.date,
    required this.items,
    this.trips = const [],
    this.requiredTrips = 1,
    this.isMultiTrip = false,
    this.isMultiVan = false,
    this.pdfUrl,
  });

  // === Computed Getters ===

  /// Total weight of all items (sum across all delivery items)
  double get totalWeight => items.fold(0.0, (sum, item) => sum + item.totalWeight);

  /// Total volume of all items (sum across all delivery items)
  double get totalVolume => items.fold(0.0, (sum, item) => sum + item.totalVolume);

  /// Total number of customers across all trips
  int get totalCustomers => trips.fold(0, (sum, trip) => sum + trip.length);

  /// Flat list of all customers (useful for quick access)
  List<Customer> get allCustomers => trips.expand((trip) => trip).toList();

  /// Convenience: first trip (most common use-case)
  List<Customer> get firstTrip => trips.isNotEmpty ? trips.first : const [];

  // === Copy With (for immutable updates like reordering) ===
  DeliveryPlan copyWith({
    DateTime? date,
    List<DeliveryItem>? items,
    List<List<Customer>>? trips,
    int? requiredTrips,
    bool? isMultiTrip,
    bool? isMultiVan,
    String? pdfUrl,
  }) {
    return DeliveryPlan(
      date: date ?? this.date,
      items: items ?? this.items,
      trips: trips ?? this.trips,
      requiredTrips: requiredTrips ?? this.requiredTrips,
      isMultiTrip: isMultiTrip ?? this.isMultiTrip,
      isMultiVan: isMultiVan ?? this.isMultiVan,
      pdfUrl: pdfUrl ?? this.pdfUrl,
    );
  }
}