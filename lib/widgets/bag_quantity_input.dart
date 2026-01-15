// lib/widgets/bag_quantity_input.dart

import 'package:flutter/material.dart';

class BagQuantityInput extends StatelessWidget {
  final String bagType;
  final int quantity;
  final ValueChanged<int> onChanged;

  const BagQuantityInput({
    Key? key,
    required this.bagType,
    required this.quantity,
    required this.onChanged,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Text(
              bagType,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const Spacer(),
            IconButton(
              icon: const Icon(Icons.remove_circle_outline),
              onPressed: quantity > 0 ? () => onChanged(quantity - 1) : null,
            ),
            Container(
              width: 60,
              alignment: Alignment.center,
              child: Text(
                "$quantity",
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.add_circle_outline, color: Color(0xFF1A5F3A)),
              onPressed: () => onChanged(quantity + 1),
            ),
          ],
        ),
      ),
    );
  }
}