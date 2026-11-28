import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/models/roof_type.dart';
import 'package:flutter_application_1/services/calculator_service.dart';

void main() {
  group('CalculatorService Tests', () {
    test(
      'calculateYieldLitres computes correct yield with metal roof (90%)',
      () {
        // 100 m² * 50 mm * 0.90 = 4500 Liters
        final result = CalculatorService.calculateYieldLitres(
          roofArea: 100.0,
          rainfall: 50.0,
          roofType: RoofType.metalSheet,
        );

        expect(result, closeTo(4500.0, 0.001));
      },
    );

    test(
      'calculateYieldLitres computes correct yield with concrete tiles (80%)',
      () {
        // 150 m² * 40 mm * 0.80 = 4800 Liters
        final result = CalculatorService.calculateYieldLitres(
          roofArea: 150.0,
          rainfall: 40.0,
          roofType: RoofType.concreteTiles,
        );

        expect(result, closeTo(4800.0, 0.001));
      },
    );

    test(
      'calculateYieldLitres returns 0 for non-positive area or rainfall',
      () {
        expect(
          CalculatorService.calculateYieldLitres(
            roofArea: 0,
            rainfall: 50,
            roofType: RoofType.metalSheet,
          ),
          equals(0.0),
        );

        expect(
          CalculatorService.calculateYieldLitres(
            roofArea: 100,
            rainfall: -10,
            roofType: RoofType.metalSheet,
          ),
          equals(0.0),
        );
      },
    );

    test(
      'calculateYieldLitres correctly converts square feet to square meters',
      () {
        // 1000 sqft * 0.09290304 = 92.90304 sqm
        // 92.90304 * 50 mm * 0.90 = ~4180.6368 L
        final result = CalculatorService.calculateYieldLitres(
          roofArea: 1000.0,
          rainfall: 50.0,
          roofType: RoofType.metalSheet,
          areaUnit: AreaUnit.squareFeet,
        );

        expect(result, closeTo(4180.6368, 0.01));
      },
    );

    test('estimateRecommendedTankLitres provides reasonable buffer', () {
      expect(
        CalculatorService.estimateRecommendedTankLitres(5000),
        equals(1500.0),
      );
      expect(CalculatorService.estimateRecommendedTankLitres(0), equals(0.0));
      expect(
        CalculatorService.estimateRecommendedTankLitres(500),
        equals(200.0),
      );
    });

    test('Unit conversions are accurate', () {
      expect(CalculatorService.litresToGallons(1000), closeTo(264.172, 0.01));
      expect(CalculatorService.gallonsToLitres(264.172), closeTo(1000, 0.01));
      expect(CalculatorService.inchesToMm(1.0), equals(25.4));
      expect(CalculatorService.mmToInches(25.4), equals(1.0));
    });

    test('estimateCostSavings calculates savings based on volume', () {
      // 10,000 L at $1.80/1000L = $18.00
      expect(
        CalculatorService.estimateCostSavings(10000),
        closeTo(18.0, 0.001),
      );
      expect(CalculatorService.estimateCostSavings(0), equals(0.0));
    });
  });
}
