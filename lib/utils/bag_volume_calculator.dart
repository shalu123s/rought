// lib/utils/bag_volume_calculator.dart

class BagVolumeCalculator {
  static final Map<String, double> bagVolumes = {
    "5kg": 0.015,
    "10kg": 0.028,
    "20kg": 0.055,
    "25kg": 0.068,
    "40kg": 0.110,
  };

  static double getVolume(String bagType, int quantity) {
    final volumePerBag = bagVolumes[bagType] ?? 0.060; // fallback
    return volumePerBag * quantity;
  }

  static int getWeight(String bagType, int quantity) {
    final kg = int.tryParse(bagType.replaceAll('kg', '')) ?? 20;
    return kg * quantity;
  }
}