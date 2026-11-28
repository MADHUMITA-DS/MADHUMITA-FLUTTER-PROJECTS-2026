import 'package:flutter/material.dart';
import 'package:animalrescue/models/rescue_pet.dart';
import 'package:animalrescue/screens/pet_card.dart';
import 'package:animalrescue/widgets/rescue_widgets.dart';

class SavedPage extends StatelessWidget {
  const SavedPage({
    required this.pets,
    required this.favorites,
    required this.onToggleFavorite,
    super.key,
  });

  final List<RescuePet> pets;
  final Set<String> favorites;
  final ValueChanged<String> onToggleFavorite;

  @override
  Widget build(BuildContext context) {
    final savedPets = pets.where((pet) => favorites.contains(pet.id)).toList();
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        children: [
          const PageHeading(
            title: 'Your saved friends',
            subtitle: 'Keep the ones you love close.',
          ),
          const SizedBox(height: 20),
          if (savedPets.isEmpty)
            const EmptyState(
              icon: Icons.favorite_border,
              title: 'No saved pets yet',
              message: 'Tap the heart on a pet to save them here.',
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: savedPets.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                childAspectRatio: .70,
              ),
              itemBuilder: (context, index) => PetCard(
                pet: savedPets[index],
                isFavorite: true,
                onFavorite: () => onToggleFavorite(savedPets[index].id),
              ),
            ),
        ],
      ),
    );
  }
}
