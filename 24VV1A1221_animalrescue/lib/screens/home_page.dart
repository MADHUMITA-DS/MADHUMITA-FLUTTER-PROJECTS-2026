import 'package:flutter/material.dart';
import 'package:animalrescue/models/rescue_pet.dart';
import 'package:animalrescue/screens/pet_card.dart';
import 'package:animalrescue/theme/app_colors.dart';
import 'package:animalrescue/widgets/rescue_widgets.dart';

class HomePage extends StatelessWidget {
  const HomePage({
    required this.userName,
    required this.pets,
    required this.favorites,
    required this.onToggleFavorite,
    required this.onExplore,
    super.key,
  });

  final String userName;
  final List<RescuePet> pets;
  final Set<String> favorites;
  final ValueChanged<String> onToggleFavorite;
  final VoidCallback onExplore;

  @override
  Widget build(BuildContext context) {
    final firstName = userName.split(' ').first;
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          Row(
            children: [
              const BrandMark(compact: true),
              const Spacer(),
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFFE4EDE3),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Icon(Icons.notifications_none, color: appForest),
              ),
            ],
          ),
          const SizedBox(height: 26),
          Text(
            'Hello, $firstName 👋',
            style: const TextStyle(
              color: appInk,
              fontSize: 27,
              fontWeight: FontWeight.w800,
              letterSpacing: -.7,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'A little kindness goes a long way.',
            style: TextStyle(color: appMuted, fontSize: 15),
          ),
          const SizedBox(height: 23),
          RescueBanner(onExplore: onExplore),
          const SizedBox(height: 25),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const SectionTitle('Meet your match'),
              TextButton(onPressed: onExplore, child: const Text('See all')),
            ],
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 277,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: pets.length,
              separatorBuilder: (_, _) => const SizedBox(width: 14),
              itemBuilder: (context, index) => SizedBox(
                width: 205,
                child: PetCard(
                  pet: pets[index],
                  isFavorite: favorites.contains(pets[index].id),
                  onFavorite: () => onToggleFavorite(pets[index].id),
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          const SectionTitle('Small acts, big impact'),
          const SizedBox(height: 13),
          const ImpactCard(),
        ],
      ),
    );
  }
}
