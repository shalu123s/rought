// lib/services/firestore_service.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/customer.dart';
import '../models/delivery_item.dart';
import '../models/bag_type.dart';  // ← NEW: BagType model
import '../core/constants.dart';
import '../utils/date_utils.dart';

class FirestoreService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ====================== CUSTOMERS ======================
  static Stream<List<Customer>> streamCustomers() {
    return _db
        .collection('customers')
        .orderBy('name')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Customer.fromMap(doc.id, doc.data()))
            .toList());
  }

  static Future<void> saveCustomer(Customer customer) async {
    await _db.collection('customers').doc(customer.id).set(customer.toMap());
  }

  static Future<void> deleteCustomer(String id) async {
    await _db.collection('customers').doc(id).delete();
  }

  // ====================== BAG TYPES (Dynamic) ======================
  static Stream<List<BagType>> streamBagTypes() {
    return _db
        .collection('bag_types')
        .where('isActive', isEqualTo: true)
        .orderBy('weightKg')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => BagType.fromMap(doc.id, doc.data()))
            .toList());
  }

  static Future<void> saveBagType(BagType bagType) async {
    await _db.collection('bag_types').doc(bagType.id).set(bagType.toMap());
  }

  static Future<void> deleteBagType(String id) async {
    await _db.collection('bag_types').doc(id).delete();
  }

  // ====================== QUICK ORDERS (Suggestions) ======================
  static Future<void> saveQuickOrder({
    required DateTime date,
    required String customerId,
    required String customerName,
    required List<Map<String, dynamic>> bags,
    required double totalWeight,
  }) async {
    final path = 'quick_orders/${DateUtil.formatDateForPath(date)}';
    await _db.doc(path).set({
      'date': Timestamp.fromDate(date),
      'customerId': customerId,
      'customerName': customerName,
      'bags': bags,
      'totalWeight': totalWeight,
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // ====================== DELIVERY PLANS ======================
  static Future<void> saveDeliveryPlan(DateTime date, List<DeliveryItem> items) async {
    final path = 'delivery_plans/${DateUtil.formatDateForPath(date)}';
    await _db.doc(path).set({
      'date': Timestamp.fromDate(date),
      'items': items.map((i) => i.toMap()).toList(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<List<DeliveryItem>?> getDeliveryPlan(DateTime date) async {
    final path = 'delivery_plans/${DateUtil.formatDateForPath(date)}';
    final doc = await _db.doc(path).get();
    if (!doc.exists) return null;
    final data = doc.data()!;
    return (data['items'] as List).map((e) => DeliveryItem.fromMap(e)).toList();
  }
}