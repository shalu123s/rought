// lib/screens/order_page_screen.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/customer.dart';
import '../models/bag_order.dart';
import '../models/bag_type.dart';
import '../services/firestore_service.dart';
import '../widgets/bag_quantity_input.dart';
import '../widgets/loading_overlay.dart';

class OrderPageScreen extends StatefulWidget {
  const OrderPageScreen({Key? key}) : super(key: key);

  @override
  State<OrderPageScreen> createState() => _OrderPageScreenState();
}

class _OrderPageScreenState extends State<OrderPageScreen> {
  Customer? _selectedCustomer;
  DateTime _selectedDate = DateTime.now();

  // Dynamic bag quantities (bagTypeId → quantity)
  final Map<String, int> _bagQuantities = {};

  List<BagType> _bagTypes = [];
  bool _isLoading = false;
  bool _isSaving = false;
  List<Customer> _customers = [];

  // List of saved quick orders for selected date
  List<Map<String, dynamic>> _savedOrders = [];

  @override
  void initState() {
    super.initState();
    _loadBagTypes();
    _loadCustomers();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadSavedQuickOrders(); // Refresh when date changes
  }

  Future<void> _loadBagTypes() async {
    setState(() => _isLoading = true);
    FirestoreService.streamBagTypes().listen((bagTypes) {
      setState(() {
        _bagTypes = bagTypes;
        _bagQuantities.clear();
        for (var bagType in bagTypes) {
          _bagQuantities[bagType.id] = 0;
        }
        _isLoading = false;
      });
    });
  }

  Future<void> _loadCustomers() async {
    try {
      final snapshot = await FirebaseFirestore.instance.collection('customers').get();
      setState(() {
        _customers = snapshot.docs
            .map((doc) => Customer.fromMap(doc.id, doc.data()))
            .toList();
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Failed to load customers: $e"), backgroundColor: Colors.red),
        );
      }
    }
  }

  // Load ALL quick orders for the selected date
  Future<void> _loadSavedQuickOrders() async {
    final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('quick_orders')
          .where('date', isEqualTo: Timestamp.fromDate(_selectedDate))
          .get();

      setState(() {
        _savedOrders = snapshot.docs.map((doc) => {
              'id': doc.id,
              'data': doc.data(),
            }).toList();
      });
    } catch (e) {
      debugPrint("Error loading saved orders: $e");
    }
  }

  // Edit: Load selected order into form
  void _editQuickOrder(Map<String, dynamic> orderData) async {
    final customerId = orderData['customerId'] as String;
    final customer = _customers.firstWhere(
      (c) => c.id == customerId,
      orElse: () => Customer(
        id: '',
        name: 'Unknown',
        phone: '',
        lat: 0.0,
        lng: 0.0,
        // Add any other required fields with defaults
      ),
    );

    setState(() {
      _selectedCustomer = customer;
      _bagQuantities.updateAll((key, value) => 0); // Reset
    });

    final bagsData = orderData['bags'] as List<dynamic>? ?? [];
    for (var bagData in bagsData) {
      final bagTypeName = bagData['bagType'] as String;
      final quantity = bagData['quantity'] as int;

      final matchingBag = _bagTypes.firstWhere(
        (b) => b.name == bagTypeName,
        orElse: () => BagType(id: '', name: bagTypeName, weightKg: 0, volumeM3: 0),
      );

      if (_bagQuantities.containsKey(matchingBag.id)) {
        _bagQuantities[matchingBag.id] = quantity;
      }
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Quick order loaded for editing"), backgroundColor: Colors.blue),
    );
  }

  // Delete a single quick order
  Future<void> _deleteQuickOrder(String docId) async {
    try {
      await FirebaseFirestore.instance
          .collection('quick_orders')
          .doc(docId)
          .delete();

      setState(() {
        _savedOrders.removeWhere((order) => order['id'] == docId);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Quick order deleted"), backgroundColor: Colors.red),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to delete: $e"), backgroundColor: Colors.red),
      );
    }
  }

  double get _totalWeight {
    double sum = 0.0;
    for (var entry in _bagQuantities.entries) {
      final bagType = _bagTypes.firstWhere(
        (b) => b.id == entry.key,
        orElse: () => BagType(id: "", name: "Unknown", weightKg: 0, volumeM3: 0),
      );
      sum += bagType.weightKg * entry.value;
    }
    return sum;
  }

  Future<void> _saveQuickOrder() async {
    if (_selectedCustomer == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select a customer"), backgroundColor: Colors.orange),
      );
      return;
    }

    final hasBags = _bagQuantities.values.any((q) => q > 0);
    if (!hasBags) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please add at least one bag"), backgroundColor: Colors.orange),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final bags = _bagQuantities.entries
          .where((e) => e.value > 0)
          .map((e) {
            final bagType = _bagTypes.firstWhere((b) => b.id == e.key);
            return {'bagType': bagType.name, 'quantity': e.value};
          })
          .toList();

      final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);
      final docId = '${dateStr}_${_selectedCustomer!.id}'; // Unique ID per customer per date

      await FirebaseFirestore.instance
          .collection('quick_orders')
          .doc(docId)
          .set({
        'date': Timestamp.fromDate(_selectedDate),
        'customerId': _selectedCustomer!.id,
        'customerName': _selectedCustomer!.name,
        'bags': bags,
        'totalWeight': _totalWeight,
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Quick order saved for ${_selectedCustomer!.name}!"),
            backgroundColor: Colors.green,
          ),
        );

        _loadSavedQuickOrders(); // Refresh list

        setState(() {
          _selectedCustomer = null;
          _bagQuantities.updateAll((key, value) => 0);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return LoadingOverlay(
      isLoading: _isLoading || _isSaving,
      child: Scaffold(
        appBar: AppBar(
          title: const Text("Quick Order Entry"),
          backgroundColor: const Color(0xFF1A5F3A),
          foregroundColor: Colors.white,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Date Picker
              Card(
                child: ListTile(
                  leading: const Icon(Icons.calendar_today, color: Color(0xFF1A5F3A)),
                  title: const Text("Delivery Date", style: TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(DateFormat('EEEE, dd MMM yyyy').format(_selectedDate)),
                  trailing: const Icon(Icons.edit_calendar),
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: _selectedDate,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 90)),
                    );
                    if (date != null) {
                      setState(() {
                        _selectedDate = date;
                        _loadSavedQuickOrders();
                      });
                    }
                  },
                ),
              ),
              const SizedBox(height: 20),

              // Customer Dropdown
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: DropdownButtonFormField<Customer>(
                    value: _selectedCustomer,
                    decoration: const InputDecoration(
                      labelText: "Select Customer",
                      prefixIcon: Icon(Icons.person),
                      border: InputBorder.none,
                    ),
                    hint: const Text("Choose customer"),
                    items: _customers.map((c) => DropdownMenuItem(
                          value: c,
                          child: Text("${c.name} • ${c.phone}"),
                        )).toList(),
                    onChanged: (c) {
                      setState(() {
                        _selectedCustomer = c;
                      });
                    },
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Bag Inputs
              if (_selectedCustomer != null) ...[
                Text(
                  "Bags for ${_selectedCustomer!.name}",
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1A5F3A)),
                ),
                const SizedBox(height: 12),

                ..._bagTypes.map((bagType) {
                  final qty = _bagQuantities[bagType.id] ?? 0;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: BagQuantityInput(
                      bagType: "${bagType.weightKg}kg - ${bagType.name}",
                      quantity: qty,
                      onChanged: (newQty) => setState(() => _bagQuantities[bagType.id] = newQty),
                    ),
                  );
                }),

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.green[50],
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.green.shade300),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("Total Weight:", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      Text(
                        "${_totalWeight.toStringAsFixed(0)} kg",
                        style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Color(0xFF1A5F3A)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 30),
              ],

              // Save Button
              SizedBox(
                width: double.infinity,
                height: 60,
                child: ElevatedButton.icon(
                  icon: _isSaving
                      ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white))
                      : const Icon(Icons.save, size: 28),
                  label: Text(
                    _isSaving ? "Saving..." : "Save Quick Order",
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1A5F3A),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: _isSaving ? null : _saveQuickOrder,
                ),
              ),

              const SizedBox(height: 30),

              // Saved Quick Orders List
              Text(
                "Saved Quick Orders on ${DateFormat('dd MMM yyyy').format(_selectedDate)}",
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),

              if (_savedOrders.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text("No quick orders saved for this date", style: TextStyle(color: Colors.grey)),
                )
              else
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _savedOrders.length,
                  itemBuilder: (context, index) {
                    final order = _savedOrders[index]['data'];
                    final docId = _savedOrders[index]['id'];
                    final customerName = order['customerName'] as String? ?? 'Unknown';
                    final bags = order['bags'] as List<dynamic>? ?? [];
                    final totalBags = bags.fold<int>(0, (sum, b) => sum + (b['quantity'] as int? ?? 0));
                    final totalWeight = order['totalWeight'] as double? ?? 0.0;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Colors.green.shade700,
                          child: Text("${index + 1}", style: const TextStyle(color: Colors.white)),
                        ),
                        title: Text(customerName, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("Total Bags: $totalBags"),
                            Text("Total Weight: ${totalWeight.toStringAsFixed(0)} kg"),
                          ],
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () => _deleteQuickOrder(docId),
                        ),
                        onTap: () => _editQuickOrder(order),
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}