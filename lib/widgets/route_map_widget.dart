// lib/widgets/route_map_widget.dart

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_animations/flutter_map_animations.dart';
import 'package:latlong2/latlong.dart' as lat_lng;
import '../models/customer.dart';
import '../services/map_service.dart';

class RouteMapWidget extends StatefulWidget {
  final List<Customer> optimizedRoute;
  final bool showWarehouse;
  final List<lat_lng.LatLng>? realRoadPoints;

  const RouteMapWidget({
    super.key,
    required this.optimizedRoute,
    this.showWarehouse = true,
    this.realRoadPoints,
  });

  @override
  State<RouteMapWidget> createState() => _RouteMapWidgetState();
}

class _RouteMapWidgetState extends State<RouteMapWidget> with TickerProviderStateMixin {
  late final AnimatedMapController mapController;

  @override
  void initState() {
    super.initState();
    mapController = AnimatedMapController(vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _fitRoute());
  }

  List<lat_lng.LatLng> _getRoutePoints() {
    if (widget.realRoadPoints != null && widget.realRoadPoints!.isNotEmpty) {
      return widget.realRoadPoints!;
    }

    final points = <lat_lng.LatLng>[];
    if (widget.showWarehouse) points.add(MapService.warehouseLatLng());
    points.addAll(widget.optimizedRoute.map((c) => lat_lng.LatLng(c.lat, c.lng)));
    if (widget.showWarehouse) points.add(MapService.warehouseLatLng());
    return points;
  }

  void _fitRoute() {
    final points = _getRoutePoints();
    if (points.length < 2) return;

    try {
      final bounds = LatLngBounds.fromPoints(points);
      mapController.mapController.fitCamera(
        CameraFit.bounds(
          bounds: bounds,
          padding: const EdgeInsets.fromLTRB(80, 120, 80, 140),
        ),
      );
    } catch (e) {
      debugPrint("Fit error: $e");
    }
  }

  @override
  void didUpdateWidget(covariant RouteMapWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.optimizedRoute != oldWidget.optimizedRoute ||
        widget.realRoadPoints != oldWidget.realRoadPoints) {
      _fitRoute();
    }
  }

  @override
  Widget build(BuildContext context) {
    final routePoints = _getRoutePoints();

    // Generate markers — this should always run
    final markers = MapService.buildRouteMarkers(routePoints, showWarehouse: widget.showWarehouse);

    // Debug: Print to confirm markers are created
    debugPrint("Building map with ${markers.length} markers (stops + warehouse)");

    return Card(
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: SizedBox(
          height: 440,
          child: FlutterMap(
            key: ValueKey("map_${routePoints.length}_${markers.length}"), // Force rebuild when points/markers change
            mapController: mapController.mapController,
            options: MapOptions(
              initialCenter: MapService.warehouseLatLng(),
              initialZoom: 11.5,
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
              ),
            ),
            children: [
              TileLayer(
                urlTemplate: "https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png",
                subdomains: const ['a', 'b', 'c'],
                userAgentPackageName: 'com.aljabal.onion',
                maxZoom: 19,
              ),

              // Route line
              if (routePoints.length > 1)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: routePoints,
                      color: const Color(0xFF1A5F3A),
                      strokeWidth: 7.0,
                      borderColor: Colors.white,
                      borderStrokeWidth: 3.0,
                    ),
                  ],
                ),

              // Markers layer – with key to force rebuild
              MarkerLayer(
                key: ValueKey("markers_${markers.length}"), // ← Critical: Forces redraw
                markers: markers,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    mapController.dispose();
    super.dispose();
  }
}