/// A neighbourhood / locality covered by the recycling programme.
class RecyclingArea {
  final String id;
  String name;
  int population;
  int households;
  int activeUsers;
  double totalWasteGeneratedKg;
  double totalWasteRecycledKg;

  RecyclingArea({
    required this.id,
    required this.name,
    required this.population,
    required this.households,
    required this.activeUsers,
    required this.totalWasteGeneratedKg,
    required this.totalWasteRecycledKg,
  });

  /// Percentage of waste that was actually recycled (0 - 100).
  double get recyclingRate {
    if (totalWasteGeneratedKg <= 0) return 0;
    return (totalWasteRecycledKg / totalWasteGeneratedKg) * 100;
  }

  /// Waste that still goes to landfill.
  double get nonRecycledKg => totalWasteGeneratedKg - totalWasteRecycledKg;

  /// Rough estimate of how many people live in one household.
  double get peoplePerHousehold =>
      households == 0 ? 0 : population / households;

  RecyclingArea copyWith({
    String? name,
    int? population,
    int? households,
    int? activeUsers,
    double? totalWasteGeneratedKg,
    double? totalWasteRecycledKg,
  }) {
    return RecyclingArea(
      id: id,
      name: name ?? this.name,
      population: population ?? this.population,
      households: households ?? this.households,
      activeUsers: activeUsers ?? this.activeUsers,
      totalWasteGeneratedKg:
          totalWasteGeneratedKg ?? this.totalWasteGeneratedKg,
      totalWasteRecycledKg: totalWasteRecycledKg ?? this.totalWasteRecycledKg,
    );
  }
}
