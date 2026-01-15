// lib/screens/load_calculation_screen.dart

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../models/customer.dart';
import '../models/delivery_item.dart';
import '../models/bag_order.dart';
import '../models/bag_type.dart';
import '../models/delivery_plan.dart';
import '../services/firestore_service.dart';
import '../widgets/bag_quantity_input.dart';
import '../widgets/load_summary_card.dart';
import 'van_capacity_screen.dart';

class LoadCalculationScreen extends StatefulWidget {
  final List<Customer> selectedCustomers;
  final DateTime selectedDate;

  const LoadCalculationScreen({
    Key? key,
    required this.selectedCustomers,
    required this.selectedDate,
  }) : super(key: key);

  @override
  State<LoadCalculationScreen> createState() => _LoadCalculationScreenState();
}

class _LoadCalculationScreenState extends State<LoadCalculationScreen> {
  // customerId → bagTypeId → quantity
  final Map<String, Map<String, int>> _customerQuantities = {};

  List<BagType> _bagTypes = [];
  bool _isLoadingBagTypes = true;

  // Auto-focus nodes
  final Map<String, FocusNode> _quantityFocusNodes = {};

  // Track how many quick orders were loaded
  int _loadedQuickOrdersCount = 0;

  // Debounce timer for auto-save
  final Map<String, Timer> _saveTimers = {};

  @override
  void initState() {
    super.initState();
    _loadBagTypes();
  }

  @override
  void dispose() {
    // Cancel all pending save timers
    for (var timer in _saveTimers.values) {
      timer.cancel();
    }
    for (var node in _quantityFocusNodes.values) {
      node.dispose();
    }
    super.dispose();
  }

  Future<void> _loadBagTypes() async {
    FirestoreService.streamBagTypes().listen((bagTypes) {
      setState(() {
        _bagTypes = bagTypes;
        _isLoadingBagTypes = false;

        // Initialize quantities and focus nodes
        for (var customer in widget.selectedCustomers) {
          _customerQuantities[customer.id] ??= {};
          for (var bagType in bagTypes) {
            _customerQuantities[customer.id]![bagType.id] ??= 0;
            _quantityFocusNodes['${customer.id}_${bagType.id}'] ??= FocusNode();
          }
        }

        // Load existing quick orders for all customers
        _loadQuickOrdersForAllCustomers();
      });
    });
  }

  // Load quick orders for ALL selected customers
  Future<void> _loadQuickOrdersForAllCustomers() async {
    if (widget.selectedCustomers.isEmpty) return;

    final dateStr = DateFormat('yyyy-MM-dd').format(widget.selectedDate);
    int loadedCount = 0;

    try {
      for (var customer in widget.selectedCustomers) {
        final docId = '${dateStr}_${customer.id}';

        final doc = await FirebaseFirestore.instance
            .collection('quick_orders')
            .doc(docId)
            .get();

        if (doc.exists) {
          final bagsData = doc.data()?['bags'] as List<dynamic>? ?? [];

          setState(() {
            for (var bagData in bagsData) {
              final bagTypeName = bagData['bagType'] as String? ?? '';
              final quantity = bagData['quantity'] as int? ?? 0;

              final matchingBag = _bagTypes.firstWhere(
                (b) => b.name == bagTypeName,
                orElse: () => BagType(id: '', name: bagTypeName, weightKg: 0, volumeM3: 0),
              );

              if (_customerQuantities[customer.id]!.containsKey(matchingBag.id)) {
                _customerQuantities[customer.id]![matchingBag.id] = quantity;
              }
            }
          });

          loadedCount++;
        }
      }

      if (loadedCount > 0 && mounted) {
        setState(() => _loadedQuickOrdersCount = loadedCount);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("$loadedCount quick order(s) loaded!"),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      debugPrint("Error loading quick orders: $e");
    }
  }

  // NEW: Auto-save to Firestore with debounce (1.5 seconds delay)
  void _scheduleAutoSave(String customerId) {
    _saveTimers[customerId]?.cancel();

    _saveTimers[customerId] = Timer(const Duration(milliseconds: 1500), () async {
      await _saveCustomerBags(customerId);
    });
  }

  Future<void> _saveCustomerBags(String customerId) async {
    final customer = widget.selectedCustomers.firstWhere((c) => c.id == customerId, orElse: () => Customer(id: customerId, name: 'Unknown', phone: '', lat: 0.0, lng: 0.0));

    final bagMap = _customerQuantities[customerId] ?? {};
    final bags = <Map<String, dynamic>>[];

    for (var entry in bagMap.entries) {
      if (entry.value > 0) {
        final bagType = _bagTypes.firstWhere((b) => b.id == entry.key, orElse: () => BagType(id: entry.key, name: 'Unknown', weightKg: 0, volumeM3: 0));
        bags.add({
          'bagType': bagType.name,
          'quantity': entry.value,
        });
      }
    }

    if (bags.isEmpty) return; // Don't save empty orders

    final dateStr = DateFormat('yyyy-MM-dd').format(widget.selectedDate);
    final docId = '${dateStr}_${customerId}';

    try {
      await FirebaseFirestore.instance.collection('quick_orders').doc(docId).set({
        'date': Timestamp.fromDate(widget.selectedDate),
        'customerId': customerId,
        'customerName': customer.name,
        'bags': bags,
        'totalWeight': _calculateCustomerWeight(customerId),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      debugPrint("Auto-saved bag quantities for customer $customerId");
    } catch (e) {
      debugPrint("Auto-save failed for $customerId: $e");
    }
  }

  double _calculateCustomerWeight(String customerId) {
    final quantities = _customerQuantities[customerId] ?? {};
    double sum = 0.0;
    for (var entry in quantities.entries) {
      final bagType = _bagTypes.firstWhere(
        (b) => b.id == entry.key,
        orElse: () => BagType(id: "", name: "Unknown", weightKg: 0, volumeM3: 0),
      );
      sum += bagType.weightKg * entry.value;
    }
    return sum;
  }

  double get totalWeight {
    double sum = 0.0;
    for (var customerMap in _customerQuantities.values) {
      for (var entry in customerMap.entries) {
        final bagType = _bagTypes.firstWhere(
          (b) => b.id == entry.key,
          orElse: () => BagType(id: "", name: "Unknown", weightKg: 0, volumeM3: 0),
        );
        sum += bagType.weightKg * entry.value;
      }
    }
    return sum;
  }

  double get totalVolume {
    double sum = 0.0;
    for (var customerMap in _customerQuantities.values) {
      for (var entry in customerMap.entries) {
        final bagType = _bagTypes.firstWhere(
          (b) => b.id == entry.key,
          orElse: () => BagType(id: "", name: "Unknown", weightKg: 0, volumeM3: 0),
        );
        sum += bagType.volumeM3 * entry.value;
      }
    }
    return sum;
  }

  void _updateQuantity(String customerId, String bagTypeId, int qty) {
    setState(() {
      _customerQuantities[customerId]![bagTypeId] = qty.clamp(0, 999);
    });

    // Schedule auto-save for this customer
    _scheduleAutoSave(customerId);
  }

  void _setBagTypeTotal(String customerId, String bagTypeId, int total) {
    if (total < 0) total = 0;
    setState(() {
      _customerQuantities[customerId]![bagTypeId] = total;
    });

    // Schedule auto-save
    _scheduleAutoSave(customerId);
  }

  void _proceedToVanCapacity() {
    final items = <DeliveryItem>[];

    for (var customerEntry in _customerQuantities.entries) {
      final customerId = customerEntry.key;
      final bagMap = customerEntry.value;

      final bags = <BagOrder>[];
      for (var bagEntry in bagMap.entries) {
        if (bagEntry.value > 0) {
          final bagType = _bagTypes.firstWhere((b) => b.id == bagEntry.key);
          bags.add(BagOrder(
            bagType: bagType.name,
            quantity: bagEntry.value,
          ));
        }
      }

      if (bags.isNotEmpty) {
        items.add(DeliveryItem(customerId: customerId, bags: bags));
      }
    }

    if (items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please add at least one bag"), backgroundColor: Colors.orange),
      );
      return;
    }

    final draftPlan = DeliveryPlan(
      date: widget.selectedDate,
      items: items,
      trips: [widget.selectedCustomers],
      requiredTrips: 1,
      isMultiTrip: false,
      isMultiVan: false,
    );

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => VanCapacityScreen(draftPlan: draftPlan),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingBagTypes) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: Color(0xFF1A5F3A))),
      );
    }

    if (_bagTypes.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          title: const Text("Enter Bag Quantities"),
          backgroundColor: const Color(0xFF1A5F3A),
          foregroundColor: Colors.white,
        ),
        body: const Center(
          child: Text(
            "No bag types defined.\nGo to Manage Bag Types to add some.",
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 18),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text("Enter Bag Quantities"),
        backgroundColor: const Color(0xFF1A5F3A),
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // Global Summary
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            color: Colors.grey[50],
            child: LoadSummaryCard(
              totalWeight: totalWeight,
              totalVolume: totalVolume,
              maxWeight: 1800,
              maxVolume: 8.0,
            ),
          ),

          if (_loadedQuickOrdersCount > 0)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                "Loaded $_loadedQuickOrdersCount quick order(s) for ${widget.selectedCustomers.length} customer(s)",
                style: const TextStyle(fontSize: 14, color: Colors.green, fontWeight: FontWeight.bold),
              ),
            ),

          const SizedBox(height: 10),

          // Customer List
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: widget.selectedCustomers.length,
              itemBuilder: (context, index) {
                final customer = widget.selectedCustomers[index];
                final quantities = _customerQuantities[customer.id] ?? {};

                final customerWeight = quantities.entries.fold<double>(
                  0.0,
                  (sum, e) => sum + (_bagTypes.firstWhere((b) => b.id == e.key, orElse: () => BagType(id: "", name: "", weightKg: 0, volumeM3: 0)).weightKg * e.value),
                );

                return Card(
                  elevation: 5,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  margin: const EdgeInsets.only(bottom: 20),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Customer Header
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 24,
                              backgroundColor: const Color(0xFF1A5F3A),
                              child: Text("${index + 1}", style: const TextStyle(fontSize: 20, color: Colors.white, fontWeight: FontWeight.bold)),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(customer.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                                  const SizedBox(height: 4),
                                  Text(customer.phone, style: const TextStyle(color: Colors.blueGrey)),
                                  if (customer.address != null)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 4),
                                      child: Row(
                                        children: [
                                          const Icon(Icons.location_on, size: 16, color: Colors.grey),
                                          const SizedBox(width: 4),
                                          Expanded(child: Text(customer.address!, style: const TextStyle(fontSize: 13))),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),

                        const Divider(height: 30, thickness: 1.5),

                        // Bag Type Sections
                        ..._bagTypes.map((bagType) {
                          final qty = quantities[bagType.id] ?? 0;
                          final focusNode = _quantityFocusNodes['${customer.id}_${bagType.id}']!;

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      "${bagType.weightKg}kg - ${bagType.name}",
                                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                    ),
                                    const Spacer(),
                                    SizedBox(
                                      width: 120,
                                      child: TextField(
                                        keyboardType: TextInputType.number,
                                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                        decoration: InputDecoration(
                                          labelText: "Total",
                                          hintText: "e.g. 20",
                                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                                        ),
                                        textAlign: TextAlign.center,
                                        onSubmitted: (value) {
                                          final total = int.tryParse(value) ?? 0;
                                          _setBagTypeTotal(customer.id, bagType.id, total);
                                          focusNode.requestFocus();
                                        },
                                      ),
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 8),

                                BagQuantityInput(
                                  bagType: "${bagType.weightKg}kg - ${bagType.name}",
                                  quantity: qty,
                             //     focusNode: focusNode,
                                  onChanged: (newQty) {
                                    _updateQuantity(customer.id, bagType.id, newQty);
                                  },
                                ),
                              ],
                            ),
                          );
                        }),

                        const SizedBox(height: 12),

                        // Customer Total Weight
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE8F5E8),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFF1A5F3A)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text("Vendor Total Weight:", style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                              Text(
                                "${customerWeight.toStringAsFixed(0)} kg",
                                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF1A5F3A)),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // Next Button
          Container(
            padding: const EdgeInsets.all(20),
            width: double.infinity,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.arrow_forward, size: 30),
              label: const Text("Next: Set Van Capacity → Optimize Route", style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1A5F3A),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 20),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                elevation: 8,
              ),
              onPressed: totalWeight > 0 ? _proceedToVanCapacity : null,
            ),
          ),
        ],
      ),
    );
  }
}