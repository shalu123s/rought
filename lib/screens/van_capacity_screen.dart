// lib/screens/van_capacity_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/delivery_plan.dart';
import '../models/customer.dart';
import '../utils/trip_calculator.dart';
import '../services/ors_service.dart';
import '../widgets/load_summary_card.dart';
import '../widgets/loading_overlay.dart';
import 'route_preview_screen.dart';

class VanCapacityScreen extends StatefulWidget {
  final DeliveryPlan draftPlan;

  const VanCapacityScreen({Key? key, required this.draftPlan}) : super(key: key);

  @override
  State<VanCapacityScreen> createState() => _VanCapacityScreenState();
}

class _VanCapacityScreenState extends State<VanCapacityScreen> {
  final _formKey = GlobalKey<FormState>();
  final _weightController = TextEditingController(text: "1800");
  final _volumeController = TextEditingController(text: "8.0");

  bool _isOptimizing = false;
  bool _returnToWarehouse = false;

  late double totalWeight;
  late double totalVolume;

  @override
  void initState() {
    super.initState();
    // Calculate totals from items (using getter from new model)
    totalWeight = widget.draftPlan.totalWeight;
    totalVolume = widget.draftPlan.totalVolume;
  }

  Future<void> _optimizeRoute() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isOptimizing = true);

    final maxWeight = double.parse(_weightController.text);
    final maxVolume = double.parse(_volumeController.text);

    // Calculate minimum number of trips needed
    int minTrips = TripCalculator.calculateRequiredTrips(
      totalWeight: totalWeight,
      totalVolume: totalVolume,
      maxWeight: maxWeight,
      maxVolume: maxVolume,
    );

    // Split customers into as many trips as needed
    List<List<Customer>> allTrips = [];
    List<Customer> remaining = List.from(widget.draftPlan.allCustomers); // Use flat list from model

    while (remaining.isNotEmpty) {
      // Take roughly equal-sized chunks
      final currentTripSize = (remaining.length / minTrips).ceil();
      final currentTrip = remaining.take(currentTripSize).toList();
      allTrips.add(currentTrip);
      remaining = remaining.skip(currentTripSize).toList();

      // Reduce remaining trips count
      minTrips = (remaining.isEmpty) ? 0 : minTrips - 1;
    }

    final requiredTrips = allTrips.length;

    try {
      // Optimize each trip individually
      List<List<Customer>> optimizedTrips = [];
      for (var tripCustomers in allTrips) {
        if (tripCustomers.isEmpty) continue;

        final result = await ORSService.getOptimizedRouteWithDetails(tripCustomers);
        final optimized = result['order'] as List<Customer>;
        optimizedTrips.add(optimized);
      }

      // Create final plan with all trips
      final finalPlan = DeliveryPlan(
        date: widget.draftPlan.date,
        items: widget.draftPlan.items,
        trips: optimizedTrips, // ← All trips go here
        requiredTrips: requiredTrips,
        isMultiTrip: requiredTrips > 1 && _returnToWarehouse,
        isMultiVan: false,
      );

      if (!mounted) return;

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => RoutePreviewScreen(plan: finalPlan),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Route optimization failed: $e"), backgroundColor: Colors.red),
      );
    } finally {
      setState(() => _isOptimizing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxWeight = double.tryParse(_weightController.text) ?? 1800;
    final maxVolume = double.tryParse(_volumeController.text) ?? 8.0;

    // Recalculate required trips based on current van capacity
    final trips = TripCalculator.calculateRequiredTrips(
      totalWeight: totalWeight,
      totalVolume: totalVolume,
      maxWeight: maxWeight,
      maxVolume: maxVolume,
    );

    return LoadingOverlay(
      isLoading: _isOptimizing,
      message: "Calculating routes...",
      child: Scaffold(
        appBar: AppBar(
          title: const Text("Van Capacity & Trips"),
          backgroundColor: const Color(0xFF1A5F3A),
          foregroundColor: Colors.white,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                LoadSummaryCard(
                  totalWeight: totalWeight,
                  totalVolume: totalVolume,
                  maxWeight: maxWeight,
                  maxVolume: maxVolume,
                ),

                const SizedBox(height: 30),

                // Van Capacity Input
                Card(
                  elevation: 4,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "Van Capacity",
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1A5F3A)),
                        ),
                        const SizedBox(height: 20),
                        TextFormField(
                          controller: _weightController,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          decoration: InputDecoration(
                            labelText: "Max Weight (kg)",
                            prefixIcon: const Icon(Icons.scale, color: Color(0xFF1A5F3A)),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            filled: true,
                            fillColor: Colors.grey[50],
                          ),
                          validator: (v) => v!.isEmpty ? "Required" : null,
                        ),
                        const SizedBox(height: 20),
                        TextFormField(
                          controller: _volumeController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: InputDecoration(
                            labelText: "Max Volume (m³)",
                            prefixIcon: const Icon(Icons.space_dashboard, color: Color(0xFF1A5F3A)),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            filled: true,
                            fillColor: Colors.grey[50],
                          ),
                          validator: (v) => v!.isEmpty ? "Required" : null,
                        ),
                      ],
                    ),
                  ),
                ),

                // Overload Warning + Option
                if (trips > 1) ...[
                  const SizedBox(height: 20),
                  Card(
                    color: Colors.orange[50],
                    elevation: 6,
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.warning_amber, color: Colors.orange, size: 28),
                              const SizedBox(width: 12),
                              Text(
                                "Load requires $trips trips",
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.orange),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          CheckboxListTile(
                            value: _returnToWarehouse,
                            onChanged: (v) => setState(() => _returnToWarehouse = v!),
                            title: const Text(
                              "Return to warehouse between trips (1 van)",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            subtitle: const Text("Driver unloads, returns, reloads, and continues until all delivered"),
                            controlAffinity: ListTileControlAffinity.leading,
                            activeColor: const Color(0xFF1A5F3A),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 40),

                SizedBox(
                  width: double.infinity,
                  height: 60,
                  child: ElevatedButton.icon(
                    icon: _isOptimizing
                        ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white))
                        : const Icon(Icons.route_outlined, size: 30),
                    label: Text(
                      _isOptimizing ? "Calculating Routes..." : "Optimize Route Now",
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1A5F3A),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      elevation: 10,
                    ),
                    onPressed: _isOptimizing ? null : _optimizeRoute,
                  ),
                ),

                const SizedBox(height: 20),
                const Text(
                  "Real roads • Accurate time & distance • Free in Oman",
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _weightController.dispose();
    _volumeController.dispose();
    super.dispose();
  }
}