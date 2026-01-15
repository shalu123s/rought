// lib/services/map_service.dart

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' as lat_lng;
import '../core/constants.dart';

class MapService {
  static lat_lng.LatLng warehouseLatLng() => lat_lng.LatLng(Constants.warehouseLat, Constants.warehouseLng);

  static List<Marker> buildRouteMarkers(List<lat_lng.LatLng> points, {bool showWarehouse = true}) {
    final markers = <Marker>[];

    for (int i = 0; i < points.length; i++) {
      final point = points[i];
      final isWarehouse = showWarehouse && (i == 0 || i == points.length - 1);

      String text = "";
      Color color = const Color(0xFF1A5F3A);
      if (isWarehouse) {
        text = "W";
        color = const Color(0xFFE8B923); // Gold
      } else {
        text = (i == 0) ? "1" : "$i";
      }

      markers.add(
        Marker(
          point: point,
          width: 50,
          height: 50,
          child: Container(
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 3),
            ),
            child: Center(
              child: Text(
                text,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
              ),
            ),
          ),
        ),
      );
    }

    return markers;
  }
}