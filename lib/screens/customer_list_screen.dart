// lib/screens/customer_list_screen.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';
import 'package:universal_html/html.dart' as html;
import '../models/customer.dart';
import '../services/firestore_service.dart';
import 'customer_form_screen.dart';

class CustomerListScreen extends StatefulWidget {
  final bool showCheckboxes;
  final Function(Customer)? onCustomerSelected;

  const CustomerListScreen({
    Key? key,
    this.showCheckboxes = false,
    this.onCustomerSelected,
  }) : super(key: key);

  @override
  State<CustomerListScreen> createState() => _CustomerListScreenState();
}

class _CustomerListScreenState extends State<CustomerListScreen> {
  final Set<String> _selectedIds = {};
  List<Customer> _allCustomers = [];

  void _addNewCustomer() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CustomerFormScreen()),
    );
    if (result == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Customer added!"), backgroundColor: Colors.green),
      );
    }
  }

  void _editCustomer(Customer customer) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => CustomerFormScreen(existingCustomer: customer)),
    );
    if (result == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Customer updated!"), backgroundColor: Colors.green),
      );
    }
  }

  void _deleteCustomer(Customer customer) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Delete Customer?"),
        content: Text("Remove ${customer.name} permanently?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Cancel")),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Delete", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await FirestoreService.deleteCustomer(customer.id);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("${customer.name} deleted"), backgroundColor: Colors.red),
      );
    }
  }

  // === EXPORT TO EXCEL ===
  void _exportToExcel() async {
    if (_allCustomers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("No customers to export")),
      );
      return;
    }

    var excel = Excel.createExcel();
    Sheet sheet = excel['Customers'];

    // Header
    sheet.appendRow([
      TextCellValue("Name"),
      TextCellValue("Phone"),
      TextCellValue("Address"),
      TextCellValue("Notes"),
      TextCellValue("Latitude"),
      TextCellValue("Longitude"),
    ]);

    // Data
    for (var c in _allCustomers) {
      sheet.appendRow([
        TextCellValue(c.name),
        TextCellValue(c.phone),
        TextCellValue(c.address ?? ""),
        TextCellValue(c.notes ?? ""),
        DoubleCellValue(c.lat),
        DoubleCellValue(c.lng),
      ]);
    }

    final bytes = excel.encode()!;

    // Download in browser
    final blob = html.Blob([bytes]);
    final url = html.Url.createObjectUrlFromBlob(blob);
    final anchor = html.AnchorElement(href: url)
      ..setAttribute("download", "salalah_customers_${DateTime.now().toIso8601String().split('T')[0]}.xlsx")
      ..click();
    html.Url.revokeObjectUrl(url);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Customers exported successfully!"), backgroundColor: Colors.green),
    );
  }

  // === IMPORT FROM EXCEL ===
  void _importFromExcel() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['xlsx', 'xls'],
      withData: true,
    );

    if (result == null || result.files.isEmpty) return;

    final bytes = result.files.first.bytes;
    if (bytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Failed to read file"), backgroundColor: Colors.red),
      );
      return;
    }

    var excel = Excel.decodeBytes(bytes);
    final sheet = excel.tables.keys.first;
    final rows = excel.tables[sheet]!.rows.skip(1); // skip header

    int added = 0;
    final batch = FirebaseFirestore.instance.batch();

    for (var row in rows) {
      if (row.length < 6) continue;

      final name = (row[0]?.value ?? "").toString().trim();
      final phone = (row[1]?.value ?? "").toString().trim();
      final address = (row[2]?.value ?? "").toString().trim();
      final notes = (row[3]?.value ?? "").toString().trim();
      final lat = double.tryParse((row[4]?.value ?? 0).toString()) ?? 17.015;
      final lng = double.tryParse((row[5]?.value ?? 0).toString()) ?? 54.09;

      if (name.isEmpty || phone.isEmpty) continue;

      final docRef = FirebaseFirestore.instance.collection('customers').doc();
      batch.set(docRef, {
        'name': name,
        'phone': phone,
        'address': address.isEmpty ? null : address,
        'notes': notes.isEmpty ? null : notes,
        'lat': lat,
        'lng': lng,
      });
      added++;
    }

    await batch.commit();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("$added customers imported successfully!"), backgroundColor: Colors.green),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.showCheckboxes ? "Select Customers" : "All Customers"),
        backgroundColor: const Color(0xFF1A5F3A),
        foregroundColor: Colors.white,
        actions: [
          if (!widget.showCheckboxes) ...[
            IconButton(
              icon: const Icon(Icons.download),
              onPressed: _exportToExcel,
              tooltip: "Export to Excel",
            ),
            IconButton(
              icon: const Icon(Icons.upload_file),
              onPressed: _importFromExcel,
              tooltip: "Import from Excel",
            ),
          ],
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addNewCustomer,
        backgroundColor: const Color(0xFF1A5F3A),
        icon: const Icon(Icons.person_add),
        label: const Text("Add Customer"),
      ),
      body: StreamBuilder<List<Customer>>(
        stream: FirestoreService.streamCustomers(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text("Error: ${snapshot.error}"));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

          _allCustomers = snapshot.data!;

          if (_allCustomers.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.people_outline, size: 80, color: Colors.grey),
                  const Text("No customers yet", style: TextStyle(fontSize: 20)),
                  ElevatedButton.icon(
                    onPressed: _addNewCustomer,
                    icon: const Icon(Icons.add),
                    label: const Text("Add Your First Customer"),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: _allCustomers.length,
            itemBuilder: (context, index) {
              final customer = _allCustomers[index];
              final isSelected = _selectedIds.contains(customer.id);

              return Card(
                elevation: 3,
                margin: const EdgeInsets.only(bottom: 12),
                child: InkWell(
                  onTap: widget.showCheckboxes
                      ? () {
                          setState(() {
                            if (isSelected) {
                              _selectedIds.remove(customer.id);
                            } else {
                              _selectedIds.add(customer.id);
                            }
                          });
                          widget.onCustomerSelected?.call(customer);
                        }
                      : null,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        if (widget.showCheckboxes)
                          Checkbox(
                            value: isSelected,
                            onChanged: (v) {
                              setState(() {
                                if (v == true) _selectedIds.add(customer.id);
                                else _selectedIds.remove(customer.id);
                              });
                              widget.onCustomerSelected?.call(customer);
                            },
                            activeColor: const Color(0xFF1A5F3A),
                          ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(customer.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                              Text(customer.phone, style: const TextStyle(color: Colors.blue)),
                              if (customer.address != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.location_on, size: 16, color: Colors.grey),
                                      const SizedBox(width: 4),
                                      Expanded(child: Text(customer.address!, style: const TextStyle(fontSize: 12))),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (!widget.showCheckboxes)
                          PopupMenuButton(
                            onSelected: (value) {
                              if (value == "edit") _editCustomer(customer);
                              if (value == "delete") _deleteCustomer(customer);
                            },
                            itemBuilder: (context) => [
                              const PopupMenuItem(value: "edit", child: Text("Edit")),
                              const PopupMenuItem(value: "delete", child: Text("Delete", style: TextStyle(color: Colors.red))),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}