import 'package:flutter/material.dart';

/// Types of waste the user can add to the app.
enum WasteCategory { plastic, paper, glass, metal, eWaste, organic, other }

extension WasteCategoryInfo on WasteCategory {
  String get label => switch (this) {
    WasteCategory.plastic => 'Plastic',
    WasteCategory.paper => 'Paper',
    WasteCategory.glass => 'Glass',
    WasteCategory.metal => 'Metal',
    WasteCategory.eWaste => 'E-Waste',
    WasteCategory.organic => 'Organic Waste',
    WasteCategory.other => 'Other',
  };

  IconData get icon => switch (this) {
    WasteCategory.plastic => Icons.local_drink_outlined,
    WasteCategory.paper => Icons.description_outlined,
    WasteCategory.glass => Icons.local_bar_outlined,
    WasteCategory.metal => Icons.build_outlined,
    WasteCategory.eWaste => Icons.memory_outlined,
    WasteCategory.organic => Icons.grass_outlined,
    WasteCategory.other => Icons.category_outlined,
  };

  Color get color => switch (this) {
    WasteCategory.plastic => const Color(0xFF0288D1),
    WasteCategory.paper => const Color(0xFFF9A825),
    WasteCategory.glass => const Color(0xFF00897B),
    WasteCategory.metal => const Color(0xFF6D4C41),
    WasteCategory.eWaste => const Color(0xFF7E57C2),
    WasteCategory.organic => const Color(0xFF7CB342),
    WasteCategory.other => const Color(0xFF757575),
  };

  /// Points earned for every kilogram of this waste type.
  double get pointsPerKg => switch (this) {
    WasteCategory.metal => 25,
    WasteCategory.eWaste => 30,
    _ => 10,
  };
}

/// Verification state of a waste record. Only an admin can change it.
enum VerificationStatus { pending, verified, rejected }

extension VerificationStatusInfo on VerificationStatus {
  String get label => switch (this) {
    VerificationStatus.pending => 'Pending',
    VerificationStatus.verified => 'Verified',
    VerificationStatus.rejected => 'Rejected',
  };

  Color get color => switch (this) {
    VerificationStatus.pending => const Color(0xFFF9A825),
    VerificationStatus.verified => const Color(0xFF2E7D32),
    VerificationStatus.rejected => const Color(0xFFC62828),
  };

  IconData get icon => switch (this) {
    VerificationStatus.pending => Icons.hourglass_top_outlined,
    VerificationStatus.verified => Icons.verified_outlined,
    VerificationStatus.rejected => Icons.cancel_outlined,
  };
}

/// One entry created by the user from the "Add Waste" screen.
class WasteRecord {
  final String id;
  final String userId;
  String userName;
  String area;
  WasteCategory category;
  double weightKg;
  String description;
  DateTime date;

  /// Name of the photo the user picked (dummy image picker, no real file).
  String? photoName;

  VerificationStatus status;

  /// Points that were added to the user for this record.
  int pointsEarned;

  WasteRecord({
    required this.id,
    required this.userId,
    required this.userName,
    required this.area,
    required this.category,
    required this.weightKg,
    required this.date,
    this.description = '',
    this.photoName,
    this.status = VerificationStatus.pending,
    this.pointsEarned = 0,
  });

  /// Calculates the points for a given category and weight.
  static int calculatePoints(WasteCategory category, double weightKg) {
    return (category.pointsPerKg * weightKg).round();
  }

  WasteRecord copyWith({
    WasteCategory? category,
    double? weightKg,
    String? description,
    DateTime? date,
    String? photoName,
    VerificationStatus? status,
    int? pointsEarned,
    String? area,
  }) {
    return WasteRecord(
      id: id,
      userId: userId,
      userName: userName,
      area: area ?? this.area,
      category: category ?? this.category,
      weightKg: weightKg ?? this.weightKg,
      description: description ?? this.description,
      date: date ?? this.date,
      photoName: photoName ?? this.photoName,
      status: status ?? this.status,
      pointsEarned: pointsEarned ?? this.pointsEarned,
    );
  }
}
