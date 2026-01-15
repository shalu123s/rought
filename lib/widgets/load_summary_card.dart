// lib/widgets/load_summary_card.dart

import 'package:flutter/material.dart';
import '../utils/trip_calculator.dart';

class LoadSummaryCard extends StatelessWidget {
  final double totalWeight;
  final double totalVolume;
  final double maxWeight;
  final double maxVolume;

  const LoadSummaryCard({
    Key? key,
    required this.totalWeight,
    required this.totalVolume,
    required this.maxWeight,
    required this.maxVolume,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final trips = TripCalculator.calculateRequiredTrips(
      totalWeight: totalWeight,
      totalVolume: totalVolume,
      maxWeight: maxWeight,
      maxVolume: maxVolume,
    );

    final bool isOverloaded = trips > 4;

    return Card(
      color: isOverloaded ? Colors.red[50] : Colors.green[50],
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Text("LOAD SUMMARY", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const Divider(),
            _buildRow("Total Weight", "${totalWeight.toStringAsFixed(0)} kg", Icons.scale),
            _buildRow("Total Volume", "${totalVolume.toStringAsFixed(2)} m³", Icons.space_bar),
          //  _buildRow("Van Capacity", "$maxWeight kg / $maxVolume m³", Icons.local_shipping),
            const Divider(),
          //  Text(
           //   trips == 1
           //       ? "All good – 1 trip required"
           //       : "Warning: $trips trips required!",
           //   style: TextStyle(
           //     fontSize: 18,
           //     fontWeight: FontWeight.bold,
            //    color: isOverloaded ? Colors.red[800] : Colors.green[800],
            //  ),
          //  ),
          ],
        ),
      ),
    );
  }

  Widget _buildRow(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF1A5F3A)),
          const SizedBox(width: 10),
          Text("$label:", style: const TextStyle(fontWeight: FontWeight.bold)),
          const Spacer(),
          Text(value, style: const TextStyle(fontSize: 16)),
        ],
      ),
    );
  }
}