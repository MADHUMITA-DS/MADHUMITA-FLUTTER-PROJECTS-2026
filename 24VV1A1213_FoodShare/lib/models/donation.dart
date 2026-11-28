class Donation {
  final String id;
  final String foodName;
  final String quantity;
  final String location;
  final String description;
  final String donorName;
  String status;

  Donation({
    required this.id,
    required this.foodName,
    required this.quantity,
    required this.location,
    required this.description,
    required this.donorName,
    this.status = 'Available',
  });
}

class FoodRequest {
  final String id;
  final String foodName;
  final String requesterName;
  final String location;
  String status;

  FoodRequest({
    required this.id,
    required this.foodName,
    required this.requesterName,
    required this.location,
    this.status = 'Requested',
  });
}