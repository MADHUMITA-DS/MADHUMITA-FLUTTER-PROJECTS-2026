import 'package:flutter/material.dart';
import 'package:animalrescue/models/rescue_report.dart';
import 'package:animalrescue/theme/app_colors.dart';

class RescueReportsPage extends StatelessWidget {
  const RescueReportsPage({required this.reports, super.key});

  final List<RescueReport> reports;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Rescue reports')),
      body: reports.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(28),
                child: Text(
                  'Reports you submit will be saved here on this device.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: appMuted, height: 1.5),
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(20),
              itemCount: reports.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final report = reports[index];
                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        report.animalType,
                        style: const TextStyle(
                          color: appInk,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        'Location: ${report.location}',
                        style: const TextStyle(color: appMuted),
                      ),
                      const SizedBox(height: 9),
                      Text(report.details, style: const TextStyle(height: 1.4)),
                      const SizedBox(height: 9),
                      Text(
                        'Saved ${report.submittedAt.toLocal().toString().split(' ').first}',
                        style: const TextStyle(color: appMuted, fontSize: 12),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
