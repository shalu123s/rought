// lib/screens/route_preview_screen.dart

import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart' as lat_lng;
import 'package:url_launcher/url_launcher.dart';
import '../models/delivery_plan.dart';
import '../models/customer.dart';
import '../widgets/route_map_widget.dart';
import '../widgets/loading_overlay.dart';
import 'printable_sheet_screen.dart';
import '../services/ors_service.dart';
import '../core/constants.dart';

class RoutePreviewScreen extends StatefulWidget {
  final DeliveryPlan plan;

  const RoutePreviewScreen({Key? key, required this.plan}) : super(key: key);

  @override
  State<RoutePreviewScreen> createState() => _RoutePreviewScreenState();
}

class _RoutePreviewScreenState extends State<RoutePreviewScreen> {
  bool _isLoading = false;

  // Mutable copy of all trips (for drag/reorder)
  late List<List<Customer>> _trips;

  // Route data per trip
  List<double> _distancesKm = [];
  List<int> _durationsMin = [];
  List<List<lat_lng.LatLng>> _roadPoints = [];
  List<Key> _mapKeys = [];

  @override
  void initState() {
    super.initState();
    // Deep copy of trips so we can reorder without mutating original plan
    _trips = widget.plan.trips.map((trip) => List<Customer>.from(trip)).toList();

    // Initialize route data arrays
    _distancesKm = List<double>.filled(_trips.length, 0.0);
    _durationsMin = List<int>.filled(_trips.length, 0);
    _roadPoints = List.generate(_trips.length, (_) => <lat_lng.LatLng>[]);
    _mapKeys = List.generate(_trips.length, (_) => UniqueKey());

    _recalculateAllRoutes(); // Load routes initially
  }

  Future<void> _recalculateAllRoutes() async {
    setState(() => _isLoading = true);

    try {
      for (int i = 0; i < _trips.length; i++) {
        final tripCustomers = _trips[i];
        if (tripCustomers.isEmpty) continue;

        final result = await ORSService.getOptimizedRouteWithDetails(tripCustomers);

        // Safe casting for polyline points
        final rawPoints = result['polylinePoints'] as List<dynamic>? ?? [];
        final typedPoints = rawPoints
            .whereType<Map<String, dynamic>>()
            .map((p) => lat_lng.LatLng(
                  (p['lat'] as num?)?.toDouble() ?? 0.0,
                  (p['lng'] as num?)?.toDouble() ?? 0.0,
                ))
            .toList();

        if (mounted) {
          setState(() {
            _distancesKm[i] = (result['distanceKm'] as num?)?.toDouble() ?? 0.0;
            _durationsMin[i] = (result['durationMin'] as num?)?.toInt() ?? 0;
            _roadPoints[i] = typedPoints;
            _mapKeys[i] = UniqueKey(); // Force map rebuild
          });
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Route recalculation failed: $e"), backgroundColor: Colors.orange),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _openInGoogleMaps() async {
    // For simplicity, open first trip only in Google Maps
    final customers = _trips.isNotEmpty ? _trips.first : <Customer>[];
    if (customers.isEmpty) return;

    final warehouseLat = Constants.warehouseLat;
    final warehouseLng = Constants.warehouseLng;
    final waypoints = customers.map((c) => '${c.lat},${c.lng}').join('|');

    final url = Uri.parse(
      'https://www.google.com/maps/dir/?api=1'
      '&origin=$warehouseLat,$warehouseLng'
      '&destination=$warehouseLat,$warehouseLng'
      '&waypoints=$waypoints'
      '&travelmode=driving',
    );

    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Could not open Google Maps")),
      );
    }
  }

  String _formatDuration(int minutes) {
    if (minutes == 0) return "0 min";
    final hours = minutes ~/ 60;
    final mins = minutes % 60;
    return hours > 0 ? "${hours}h ${mins}min" : "${mins}min";
  }

  Widget _buildTripSection({
    required int tripIndex,
    required String title,
    required List<Customer> customers,
    required double distanceKm,
    required int durationMin,
    required List<lat_lng.LatLng> roadPoints,
    required Key mapKey,
    required void Function(int oldIndex, int newIndex) onReorder,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              const Icon(Icons.local_shipping, color: Color(0xFF1A5F3A)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF1A5F3A)),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text("${distanceKm.toStringAsFixed(1)} km", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  Text(_formatDuration(durationMin), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ],
              ),
            ],
          ),
        ),

        // Map
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: SizedBox(
            height: 300,
            child: RouteMapWidget(
              key: mapKey,
              optimizedRoute: customers,
              showWarehouse: true,
              realRoadPoints: roadPoints.isNotEmpty ? roadPoints : null,
            ),
          ),
        ),

        const SizedBox(height: 16),

        // Draggable Stops List
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            "Stops Order (${customers.length}) – Drag to change",
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 8),
        ReorderableListView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          proxyDecorator: (child, index, animation) => Material(
            elevation: 6,
            color: Colors.transparent,
            child: child,
          ),
          onReorder: onReorder,
          children: customers.asMap().entries.map((entry) {
            final idx = entry.key;
            final customer = entry.value;
            return Card(
              key: ValueKey(customer.id),
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: ListTile(
                leading: CircleAvatar(
                  radius: 22,
                  backgroundColor: const Color(0xFF1A5F3A),
                  child: Text(
                    "${idx + 1}",
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                ),
                title: Text(customer.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(customer.phone),
                    if (customer.address != null) Text(customer.address!, style: const TextStyle(fontSize: 12)),
                  ],
                ),
                trailing: const Icon(Icons.drag_handle, color: Colors.grey),
              ),
            );
          }).toList(),
        ),

        const SizedBox(height: 24),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final totalWeight = widget.plan.totalWeight;
    final totalTrips = widget.plan.trips.length; // Use actual number of trips

    return LoadingOverlay(
      isLoading: _isLoading,
      message: "Recalculating routes...",
      child: Scaffold(
        appBar: AppBar(
          title: Text("Delivery Route ($totalTrips ${totalTrips == 1 ? 'Trip' : 'Trips'}) - Drag to Reorder"),
          backgroundColor: const Color(0xFF1A5F3A),
          foregroundColor: Colors.white,
          actions: [
            IconButton(
              icon: const Icon(Icons.map),
              onPressed: _openInGoogleMaps,
              tooltip: "Open in Google Maps",
            ),
          ],
        ),
        body: SingleChildScrollView(
          child: Column(
            children: [
              // Global Summary
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                color: const Color(0xFF1A5F3A),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _summaryItem(Icons.people, "${widget.plan.totalCustomers}", "Customers"),
                    _summaryItem(Icons.scale, "${totalWeight.toStringAsFixed(0)} kg", "Load"),
                    _summaryItem(Icons.local_shipping, "$totalTrips", "Trips", color: totalTrips > 1 ? Colors.orange : Colors.white),
                  ],
                ),
              ),

              // Render ALL trips dynamically
              ...List.generate(_trips.length, (index) {
                final title = "Trip ${index + 1}";
                final customers = _trips[index];
                final distance = index < _distancesKm.length ? _distancesKm[index] : 0.0;
                final duration = index < _durationsMin.length ? _durationsMin[index] : 0;
                final points = index < _roadPoints.length ? _roadPoints[index] : <lat_lng.LatLng>[];
                final mapKey = index < _mapKeys.length ? _mapKeys[index] : UniqueKey();

                return Column(
                  children: [
                    // Return banner between trips (except first)
                    if (index > 0)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        color: Colors.orange[50],
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.home, color: Colors.orange),
                            SizedBox(width: 8),
                            Text(
                              "Driver returns to warehouse before this trip",
                              style: TextStyle(fontWeight: FontWeight.bold, color: Colors.orange),
                            ),
                          ],
                        ),
                      ),

                    _buildTripSection(
                      tripIndex: index,
                      title: title,
                      customers: customers,
                      distanceKm: distance,
                      durationMin: duration,
                      roadPoints: points,
                      mapKey: mapKey,
                      onReorder: (oldIndex, newIndex) {
                        setState(() {
                          if (newIndex > oldIndex) newIndex -= 1;
                          final customer = customers.removeAt(oldIndex);
                          customers.insert(newIndex, customer);
                        });
                        _recalculateAllRoutes(); // Recalculate routes for all trips
                      },
                    ),
                  ],
                );
              }),

              // Print Button
              Padding(
                padding: const EdgeInsets.all(20),
                child: SizedBox(
                  width: double.infinity,
                  height: 60,
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.print, size: 28),
                    label: const Text(
                      "Generate Delivery Sheet & Print",
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1A5F3A),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      elevation: 8,
                    ),
                    onPressed: () {
                      // Pass updated reordered trips
                      final updatedPlan = widget.plan.copyWith(
                        trips: _trips,
                      );
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PrintableSheetScreen(plan: updatedPlan),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _summaryItem(IconData icon, String value, String label, {Color? color}) {
    return Column(
      children: [
        Icon(icon, color: color ?? Colors.white, size: 32),
        const SizedBox(height: 4),
        Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color ?? Colors.white)),
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
      ],
    );
  }
}