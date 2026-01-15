// lib/widgets/printable_header.dart

import 'package:flutter/material.dart';

class PrintableHeader extends StatelessWidget {
  final String title;
  final String date;

  const PrintableHeader({
    Key? key,
    required this.title,
    required this.date,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        color: Color(0xFF1A5F3A),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(12),
          topRight: Radius.circular(12),
        ),
      ),
      child: Row(
        children: [
          //Image.asset("assets/logo.png", width: 80, height: 80, errorBuilder: (_, __, ___) => const Icon(Icons.local_florist, size: 60, color: Colors.white)),
          const SizedBox(width: 20),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white),
              ),
              Text(
                "Delivery Sheet • $date",
                style: const TextStyle(fontSize: 16, color: Colors.white70),
              ),
            ],
          ),
        ],
      ),
    );
  }
}