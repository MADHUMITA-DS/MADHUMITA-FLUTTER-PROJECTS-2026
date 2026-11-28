import 'package:flutter_test/flutter_test.dart';
import 'package:noise_pollution_detector/utils/noise_classifier.dart';

void main() {
  group('NoiseClassifier', () {
    test('classifies the documented boundaries', () {
      expect(NoiseClassifier.classify(0), 'Very Quiet');
      expect(NoiseClassifier.classify(30), 'Very Quiet');
      expect(NoiseClassifier.classify(30.1), 'Quiet');
      expect(NoiseClassifier.classify(50), 'Quiet');
      expect(NoiseClassifier.classify(50.1), 'Moderate');
      expect(NoiseClassifier.classify(70), 'Moderate');
      expect(NoiseClassifier.classify(70.1), 'High');
      expect(NoiseClassifier.classify(85), 'High');
      expect(NoiseClassifier.classify(85.1), 'Very High');
      expect(NoiseClassifier.classify(100), 'Very High');
      expect(NoiseClassifier.classify(100.1), 'Dangerous');
    });
  });
}
