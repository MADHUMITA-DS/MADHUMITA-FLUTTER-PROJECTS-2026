import 'package:animalrescue/models/rescue_pet.dart';

enum ListingStatus { pending, approved, rejected }

class AnimalListing {
  const AnimalListing({
    required this.pet,
    required this.submittedBy,
    this.status = ListingStatus.pending,
  });

  final RescuePet pet;
  final String submittedBy;
  final ListingStatus status;

  AnimalListing copyWith({ListingStatus? status}) {
    return AnimalListing(
      pet: pet,
      submittedBy: submittedBy,
      status: status ?? this.status,
    );
  }
}
