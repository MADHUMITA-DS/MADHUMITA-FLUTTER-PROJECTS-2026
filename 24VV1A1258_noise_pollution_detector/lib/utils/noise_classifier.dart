class NoiseClassifier {
  static String classify(double decibel) {
    if (decibel <= 30) {
      return 'Very Quiet';
    } else if (decibel <= 50) {
      return 'Quiet';
    } else if (decibel <= 70) {
      return 'Moderate';
    } else if (decibel <= 85) {
      return 'High';
    } else if (decibel <= 100) {
      return 'Very High';
    } else {
      return 'Dangerous';
    }
  }
}
