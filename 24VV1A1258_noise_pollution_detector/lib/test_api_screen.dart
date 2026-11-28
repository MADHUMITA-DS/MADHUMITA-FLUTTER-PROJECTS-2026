import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import 'models/noise_measurement.dart';
import 'repositories/measurement_repository.dart';

class TestApiScreen extends StatelessWidget {
  const TestApiScreen({super.key});

  Future<void> sendTestData(BuildContext context) async {
    try {
      await MeasurementRepository.instance.addMeasurement(
        NoiseMeasurement(
          clientId: const Uuid().v4(),
          decibel: 68.5,
          noiseLevel: 'Moderate',
          timestamp: DateTime.now().toIso8601String(),
          duration: 5,
        ),
      );

      if (!context.mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Test measurement saved locally and queued for sync.'),
        ),
      );
    } catch (error) {
      if (!context.mounted) {
        return;
      }

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: $error')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('NoiseGuard API Test')),
      body: Center(
        child: ElevatedButton(
          onPressed: () => sendTestData(context),
          child: const Text('Create Test Measurement'),
        ),
      ),
    );
  }
}
