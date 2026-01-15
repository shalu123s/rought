// lib/screens/dashboard_screen.dart

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/customer.dart';
import '../services/firestore_service.dart';
import '../widgets/customer_checkbox_tile.dart';
import 'load_calculation_screen.dart';
import 'customer_list_screen.dart';
import 'order_page_screen.dart';
import 'item_creation_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  DateTime _selectedDate = DateTime.now();
  final Set<Customer> _selectedCustomers = {};
  bool _isLoading = false;

  // Search feature
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadQuickOrdersSuggestion();

    // Listen to search input
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.toLowerCase();
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 90)),
      builder: (context, child) => Theme(
        data: ThemeData.light().copyWith(
          colorScheme: const ColorScheme.light(primary: Color(0xFF1A5F3A)),
        ),
        child: child!,
      ),
    );
    if (date != null && date != _selectedDate) {
      setState(() {
        _selectedDate = date;
        _selectedCustomers.clear();
        _searchController.clear();
      });
      _loadQuickOrdersSuggestion(); // Reload quick orders for new date
    }
  }

  // FIXED: Load ALL quick orders for the selected date (multiple customers)
  Future<void> _loadQuickOrdersSuggestion() async {
    setState(() => _isLoading = true);

    try {
      final dateTimestamp = Timestamp.fromDate(_selectedDate);

      final snapshot = await FirebaseFirestore.instance
          .collection('quick_orders')
          .where('date', isEqualTo: dateTimestamp)
          .get();

      if (snapshot.docs.isNotEmpty) {
        final customersSnap = await FirebaseFirestore.instance.collection('customers').get();
        final allCustomers = customersSnap.docs
            .map((d) => Customer.fromMap(d.id, d.data()))
            .toList();

        setState(() {
          for (var doc in snapshot.docs) {
            final data = doc.data();
            final customerId = data['customerId'] as String?;
            if (customerId != null) {
              final customer = allCustomers.firstWhere(
                (c) => c.id == customerId,
                orElse: () => Customer(
                  id: customerId,
                  name: data['customerName'] as String? ?? 'Unknown Customer',
                  phone: '',
                  lat: 0.0,
                  lng: 0.0,
                ),
              );
              _selectedCustomers.add(customer);
            }
          }
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("${snapshot.docs.length} quick order(s) loaded for ${DateFormat('dd MMM').format(_selectedDate)}"),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 4),
            ),
          );
        }
      }
    } catch (e) {
      debugPrint("Error loading quick orders: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Failed to load quick orders: $e"), backgroundColor: Colors.orange),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _removeSelectedCustomer(Customer customer) {
    setState(() {
      _selectedCustomers.remove(customer);
    });
  }

  void _proceedToLoadCalculation() {
    if (_selectedCustomers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select at least one customer"), backgroundColor: Colors.orange),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => LoadCalculationScreen(
          selectedCustomers: _selectedCustomers.toList(),
          selectedDate: _selectedDate,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dateStr = DateFormat('EEEE, dd MMMM yyyy').format(_selectedDate);

    return Scaffold(
      appBar: AppBar(
        title: const Text("Onion Delivery Planner"),
        backgroundColor: const Color(0xFF1A5F3A),
        foregroundColor: Colors.white,
        elevation: 4,
        actions: [
          IconButton(
            icon: const Icon(Icons.today),
            onPressed: _selectDate,
            tooltip: "Change Date",
          ),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          children: [
            const DrawerHeader(
              decoration: BoxDecoration(color: Color(0xFF1A5F3A)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text("Al Jabal Onion", style: TextStyle(fontSize: 24, color: Colors.white, fontWeight: FontWeight.bold)),
                  Text("Salalah, Oman", style: TextStyle(color: Colors.white70)),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.people, color: Color(0xFF1A5F3A)),
              title: const Text("All Customers"),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CustomerListScreen())),
            ),
            ListTile(
              leading: const Icon(Icons.add_box, color: Color(0xFF1A5F3A)),
              title: const Text("Quick Order Entry"),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const OrderPageScreen())),
            ),
            ListTile(
              leading: const Icon(Icons.inventory_2, color: Color(0xFF1A5F3A)),
              title: const Text("Manage Bag Types"),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ItemCreationScreen())),
            ),
            const Divider(),
            const ListTile(
              leading: Icon(Icons.info_outline),
              title: Text("App Version"),
              subtitle: Text("1.0.0 • Salalah Edition"),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // Date Header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            color: const Color(0xFF1A5F3A),
            child: Column(
              children: [
                const Text("Delivery Date", style: TextStyle(fontSize: 16, color: Colors.white70)),
                const SizedBox(height: 8),
                Text(dateStr, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
                const SizedBox(height: 8),
                Text("${_selectedCustomers.length} customer(s) selected", style: const TextStyle(color: Colors.white70, fontSize: 16)),
              ],
            ),
          ),

          // Selected Customers Chips
          if (_selectedCustomers.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              color: Colors.green[50],
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Selected Shops:",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1A5F3A)),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _selectedCustomers.map((customer) => Chip(
                          label: Text(customer.name, style: const TextStyle(fontSize: 14)),
                          backgroundColor: const Color(0xFF1A5F3A),
                          labelStyle: const TextStyle(color: Colors.white),
                          deleteIcon: const Icon(Icons.close, size: 18, color: Colors.white),
                          onDeleted: () => _removeSelectedCustomer(customer),
                        )).toList(),
                  ),
                ],
              ),
            ),

          // Search Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: "Search by name or phone...",
                prefixIcon: const Icon(Icons.search, color: Color(0xFF1A5F3A)),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                filled: true,
                fillColor: Colors.grey[50],
              ),
            ),
          ),

          // Customer List with Search Filter
          Expanded(
            child: StreamBuilder<List<Customer>>(
              stream: FirestoreService.streamCustomers(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text("Error: ${snapshot.error}"));
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator(color: Color(0xFF1A5F3A)));
                }

                var customers = snapshot.data!;

                // Apply search filter
                if (_searchQuery.isNotEmpty) {
                  customers = customers.where((customer) {
                    final name = customer.name.toLowerCase();
                    final phone = customer.phone.toLowerCase();
                    return name.contains(_searchQuery) || phone.contains(_searchQuery);
                  }).toList();
                }

                if (customers.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.search_off, size: 80, color: Colors.grey),
                        const SizedBox(height: 16),
                        Text(
                          _searchQuery.isEmpty ? "No customers yet" : "No customers found",
                          style: const TextStyle(fontSize: 20),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: customers.length,
                  itemBuilder: (context, index) {
                    final customer = customers[index];
                    final isSelected = _selectedCustomers.contains(customer);

                    return CustomerCheckboxTile(
                      customer: customer,
                      isSelected: isSelected,
                      onChanged: (value) {
                        setState(() {
                          if (value == true) {
                            _selectedCustomers.add(customer);
                          } else {
                            _selectedCustomers.remove(customer);
                          }
                        });
                      },
                    );
                  },
                );
              },
            ),
          ),

          // Bottom Action Bar
          Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(color: Colors.white, boxShadow: [
              BoxShadow(color: Colors.black12, blurRadius: 10),
            ]),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.arrow_forward, size: 28),
                    label: Text(
                      _selectedCustomers.isEmpty
                          ? "Select Customers First"
                          : "Next: Enter Bag Quantities (${_selectedCustomers.length})",
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1A5F3A),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    onPressed: _selectedCustomers.isNotEmpty ? _proceedToLoadCalculation : null,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}