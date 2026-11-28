import 'package:flutter/material.dart';
import 'package:animalrescue/models/rescue_pet.dart';
import 'package:animalrescue/screens/add_animal_page.dart';
import 'package:animalrescue/screens/pet_card.dart';
import 'package:animalrescue/theme/app_colors.dart';
import 'package:animalrescue/widgets/rescue_widgets.dart';

class ExplorePage extends StatefulWidget {
  const ExplorePage({
    required this.pets,
    required this.favorites,
    required this.onToggleFavorite,
    required this.onAddAnimal,
    super.key,
  });

  final List<RescuePet> pets;
  final Set<String> favorites;
  final ValueChanged<String> onToggleFavorite;
  final Future<void> Function(RescuePet pet) onAddAnimal;

  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> {
  final _searchController = TextEditingController();
  String _category = 'All';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    final filtered = widget.pets.where((pet) {
      final matchesCategory = _category == 'All' || pet.type == _category;
      final matchesQuery =
          query.isEmpty ||
          pet.name.toLowerCase().contains(query) ||
          pet.breed.toLowerCase().contains(query) ||
          pet.location.toLowerCase().contains(query);
      return matchesCategory && matchesQuery;
    }).toList();
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        children: [
          Row(
            children: [
              const Expanded(
                child: PageHeading(
                  title: 'Find your friend',
                  subtitle: 'There’s a perfect companion out there.',
                ),
              ),
              IconButton.filledTonal(
                key: const Key('explore-add-animal'),
                tooltip: 'Add an animal',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => AddAnimalPage(onSubmit: widget.onAddAnimal),
                  ),
                ),
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Search name, breed, or location',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchController.text.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () {
                        _searchController.clear();
                        setState(() {});
                      },
                      icon: const Icon(Icons.close),
                    ),
            ),
          ),
          const SizedBox(height: 17),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ['All', 'Dog', 'Cat', 'Other'].map((category) {
                final selected = _category == category;
                return Padding(
                  padding: const EdgeInsets.only(right: 9),
                  child: ChoiceChip(
                    label: Text(category),
                    selected: selected,
                    onSelected: (_) => setState(() => _category = category),
                    selectedColor: const Color(0xFFDDEADD),
                    labelStyle: TextStyle(
                      color: selected ? appForest : appMuted,
                      fontWeight: FontWeight.w600,
                    ),
                    side: BorderSide.none,
                    showCheckmark: false,
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 16),
          if (filtered.isEmpty)
            const EmptyState(
              icon: Icons.search_off,
              title: 'No matches just yet',
              message: 'Try another search or category.',
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: filtered.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                childAspectRatio: .70,
              ),
              itemBuilder: (context, index) {
                final pet = filtered[index];
                return PetCard(
                  pet: pet,
                  isFavorite: widget.favorites.contains(pet.id),
                  onFavorite: () => widget.onToggleFavorite(pet.id),
                );
              },
            ),
        ],
      ),
    );
  }
}
