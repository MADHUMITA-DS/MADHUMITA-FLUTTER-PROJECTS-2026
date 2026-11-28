import 'package:flutter/material.dart';

class WaterActivity {
  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final double defaultDailyLitresPerPerson;
  final bool isPerPerson;

  const WaterActivity({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.defaultDailyLitresPerPerson,
    this.isPerPerson = true,
  });
}

class WaterDemandResult {
  final int peopleCount;
  final double dailyDemandLitres;
  final double monthlyDemandLitres;
  final double coverageDays;
  final double coveragePercentageMonthly;

  const WaterDemandResult({
    required this.peopleCount,
    required this.dailyDemandLitres,
    required this.monthlyDemandLitres,
    required this.coverageDays,
    required this.coveragePercentageMonthly,
  });
}
