// lib/services/ors_service.dart

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart' as lat_lng;
import '../models/customer.dart';
import '../core/constants.dart';

class ORSService {
  static Future<Map<String, dynamic>> getOptimizedRouteWithDetails(List<Customer> customers) async {
    if (customers.isEmpty) {
      return {'order': <Customer>[], 'distanceKm': 0.0, 'durationMin': 0, 'polylinePoints': <lat_lng.LatLng>[]};
    }

    // Optimized order (same as before)
    final jobs = customers.asMap().entries.map((e) => {
      "id": e.key,
      "location": [e.value.lng, e.value.lat],
      "service": 300, // 5 minutes per stop
    }).toList();

    final body = json.encode({
      "jobs": jobs,
      "vehicles": [{
        "id": 1,
        "profile": "driving-car",
        "start": [Constants.warehouseLng, Constants.warehouseLat],
        "end": [Constants.warehouseLng, Constants.warehouseLat],
        "capacity": [1000], // Dummy capacity (required by ORS)
      }]
    });

    final optResponse = await http.post(
      Uri.parse("https://api.openrouteservice.org/optimization"),
      headers: {"Authorization": Constants.orsApiKey, "Content-Type": "application/json"},
      body: body,
    );

    if (optResponse.statusCode != 200) throw Exception("Optimization failed: ${optResponse.body}");

    final optData = json.decode(optResponse.body);
    final jobOrder = (optData['routes'][0]['steps'] as List)
        .where((s) => s['type'] == 'job')
        .map((s) => s['id'] as int)
        .toList();

    final orderedCustomers = jobOrder.map((id) => customers[id]).toList();

    // Build full coordinate list: warehouse → customers → warehouse
    final coords = [
      [Constants.warehouseLng, Constants.warehouseLat],
      ...orderedCustomers.map((c) => [c.lng, c.lat]),
      [Constants.warehouseLng, Constants.warehouseLat],
    ];

    // Call directions API for real road route + distance/time
    final dirResponse = await http.post(
      Uri.parse("https://api.openrouteservice.org/v2/directions/driving-car?api_key=${Constants.orsApiKey}"),
      headers: {"Content-Type": "application/json"},
      body: json.encode({
        "coordinates": coords,
        "instructions": false,
      }),
    );

    if (dirResponse.statusCode != 200) throw Exception("Directions failed: ${dirResponse.body}");

    final dirData = json.decode(dirResponse.body);
    final route = dirData['routes'][0];

    final summary = route['summary'];
    final distanceKm = summary['distance'] / 1000; // Convert meters to km
    final durationMin = (summary['duration'] / 60).round(); // Convert seconds to minutes

    final encodedGeometry = route['geometry'];
    final polylinePoints = _decodePolyline(encodedGeometry);

    return {
      'order': orderedCustomers,
      'distanceKm': distanceKm,
      'durationMin': durationMin,
      'polylinePoints': polylinePoints,
    };
  }

  // Updated robust polyline decoder with safety checks
  static List<lat_lng.LatLng> _decodePolyline(String encoded) {
    final List<lat_lng.LatLng> points = [];
    int index = 0;
    int len = encoded.length;
    int lat = 0;
    int lng = 0;

    while (index < len) {
      int b;
      int shift = 0;
      int result = 0;

      // Decode latitude
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      int dlat = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lat += dlat;

      // Decode longitude
      shift = 0;
      result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      int dlng = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lng += dlng;

      // Convert to double coordinates (divide by 1e5)
      double latitude = lat / 1e5;
      double longitude = lng / 1e5;

      // Safety check — clamp to valid range and skip invalid points
      if (latitude.abs() <= 90 && longitude.abs() <= 180) {
        points.add(lat_lng.LatLng(latitude, longitude));
      } else {
        // Log or skip invalid points (rare case with corrupted data)
        print("Skipping invalid coordinate: lat=$latitude, lng=$longitude");
      }
    }

    return points;
  }
}