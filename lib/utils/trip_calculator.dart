// lib/utils/trip_calculator.dart

class TripCalculator {
  static int calculateRequiredTrips({
    required double totalWeight,
    required double totalVolume,
    required double maxWeight,
    required double maxVolume,
  }) {
    if (totalWeight <= 0 || totalVolume <= 0) return 1;

    final int tripsByWeight = (totalWeight / maxWeight).ceil();
    final int tripsByVolume = (totalVolume / maxVolume).ceil();

    return tripsByWeight > tripsByVolume ? tripsByWeight : tripsByVolume;
  }

  static String getTripSuggestionMessage({
    required double totalWeight,
    required double totalVolume,
    required double maxWeight,
    required double maxVolume,
  }) {
    final trips = calculateRequiredTrips(
      totalWeight: totalWeight,
      totalVolume: totalVolume,
      maxWeight: maxWeight,
      maxVolume: maxVolume,
    );

    if (trips == 1) {
      return "Van can handle the full load in 1 trip";
    } else {
      return "Warning: Load requires $trips trips\n"
          "• Weight needs ${ (totalWeight / maxWeight).toStringAsFixed(1) } trips\n"
          "• Volume needs ${ (totalVolume / maxVolume).toStringAsFixed(1) } trips";
    }
  }
}