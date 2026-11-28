import 'package:flutter/material.dart';
import 'package:animalrescue/models/rescue_pet.dart';
import 'package:animalrescue/theme/app_colors.dart';
import 'package:animalrescue/widgets/rescue_widgets.dart';

class PetDetailsPage extends StatefulWidget {
  const PetDetailsPage({
    required this.pet,
    required this.isFavorite,
    required this.onToggleFavorite,
    super.key,
  });

  final RescuePet pet;
  final bool isFavorite;
  final VoidCallback onToggleFavorite;

  @override
  State<PetDetailsPage> createState() => _PetDetailsPageState();
}

class _PetDetailsPageState extends State<PetDetailsPage> {
  late bool _isFavorite = widget.isFavorite;

  void _toggleFavorite() {
    widget.onToggleFavorite();
    setState(() => _isFavorite = !_isFavorite);
  }

  @override
  Widget build(BuildContext context) {
    final pet = widget.pet;
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 330,
            pinned: true,
            backgroundColor: pet.background,
            foregroundColor: appInk,
            flexibleSpace: FlexibleSpaceBar(background: PetPortrait(pet: pet)),
            actions: [
              IconButton.filledTonal(
                onPressed: _toggleFavorite,
                tooltip: _isFavorite ? 'Remove from saved' : 'Save pet',
                icon: Icon(
                  _isFavorite ? Icons.favorite : Icons.favorite_border,
                  color: const Color(0xFFCB6D65),
                ),
              ),
              const SizedBox(width: 10),
            ],
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          pet.name,
                          style: const TextStyle(
                            color: appInk,
                            fontSize: 31,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Text(pet.age, style: const TextStyle(color: appMuted)),
                    ],
                  ),
                  Text(
                    '${pet.breed} · ${pet.gender}',
                    style: const TextStyle(color: appMuted, fontSize: 15),
                  ),
                  const SizedBox(height: 17),
                  Wrap(
                    spacing: 9,
                    runSpacing: 9,
                    children: [
                      PetTag(
                        icon: Icons.location_on_outlined,
                        label: pet.location,
                      ),
                      PetTag(
                        icon: Icons.monitor_weight_outlined,
                        label: '${pet.weightKg} kg',
                      ),
                      PetTag(
                        icon: Icons.health_and_safety_outlined,
                        label: pet.condition,
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  const SectionTitle('Rescue details'),
                  const SizedBox(height: 9),
                  _DetailRow(
                    icon: Icons.location_searching,
                    label: 'Found at',
                    value: pet.location,
                  ),
                  const SizedBox(height: 9),
                  _DetailRow(
                    icon: Icons.monitor_weight_outlined,
                    label: 'Weight',
                    value: '${pet.weightKg} kg',
                  ),
                  const SizedBox(height: 9),
                  _DetailRow(
                    icon: Icons.health_and_safety_outlined,
                    label: 'Condition',
                    value: pet.condition,
                  ),
                  const SizedBox(height: 21),
                  const SectionTitle('A little about me'),
                  const SizedBox(height: 9),
                  Text(
                    pet.description,
                    style: const TextStyle(
                      color: appMuted,
                      fontSize: 15,
                      height: 1.55,
                    ),
                  ),
                  const SizedBox(height: 25),
                  SizedBox(
                    height: 54,
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () => ScaffoldMessenger.of(context)
                          .showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Thanks for your interest! Connect a rescue service to start an adoption.',
                              ),
                            ),
                          ),
                      icon: const Icon(Icons.favorite_outline),
                      label: Text('Ask about ${pet.name}'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 19, color: appForest),
        const SizedBox(width: 9),
        Text(
          '$label: ',
          style: const TextStyle(color: appInk, fontWeight: FontWeight.w600),
        ),
        Expanded(
          child: Text(value, style: const TextStyle(color: appMuted)),
        ),
      ],
    );
  }
}
