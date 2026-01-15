// lib/widgets/customer_checkbox_tile.dart

import 'package:flutter/material.dart';
import '../models/customer.dart';

class CustomerCheckboxTile extends StatelessWidget {
  final Customer customer;
  final bool isSelected;
  final ValueChanged<bool?> onChanged;

  const CustomerCheckboxTile({
    Key? key,
    required this.customer,
    required this.isSelected,
    required this.onChanged,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      child: CheckboxListTile(
        title: Text(customer.name, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text("${customer.phone}\n${customer.address ?? 'No address'}"),
        isThreeLine: true,
        value: isSelected,
        onChanged: onChanged,
        secondary: const Icon(Icons.location_on, color: Colors.green),
        activeColor: const Color(0xFF1A5F3A),
      ),
    );
  }
}