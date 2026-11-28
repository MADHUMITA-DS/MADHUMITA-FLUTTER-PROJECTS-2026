import 'package:flutter/material.dart';
import 'package:animalrescue/models/rescue_pet.dart';
import 'package:animalrescue/theme/app_colors.dart';

class RescueBanner extends StatelessWidget {
  const RescueBanner({required this.onExplore, super.key});

  final VoidCallback onExplore;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [appForest, Color(0xFF467B5B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -3,
            top: 3,
            child: Icon(
              Icons.pets,
              color: Colors.white.withValues(alpha: .14),
              size: 105,
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .15),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: const Text(
                  'A HOME IS A SECOND CHANCE',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    letterSpacing: 1,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 13),
              const Text(
                'Open your heart.\nChange a life.',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 23,
                  height: 1.15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: onExplore,
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: appForest,
                  padding: const EdgeInsets.symmetric(horizontal: 17),
                  minimumSize: const Size(0, 40),
                ),
                child: const Text('Meet the animals'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class PetPortrait extends StatelessWidget {
  const PetPortrait({required this.pet, this.compact = false, super.key});

  final RescuePet pet;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [pet.background, pet.background.withValues(alpha: .68)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        alignment: Alignment.center,
        children: [
          if (pet.imageBytes != null)
            Image.memory(
              pet.imageBytes!,
              fit: BoxFit.cover,
              semanticLabel: 'Photo of ${pet.name}, ${pet.breed}',
              errorBuilder: (context, error, stackTrace) =>
                  _PetPhotoFallback(pet: pet, compact: compact),
            )
          else if (pet.imageUrl.isNotEmpty)
            Image.network(
              pet.imageUrl,
              fit: BoxFit.cover,
              semanticLabel: 'Photo of ${pet.name}, ${pet.breed}',
              errorBuilder: (context, error, stackTrace) =>
                  _PetPhotoFallback(pet: pet, compact: compact),
            )
          else
            _PetPhotoFallback(pet: pet, compact: compact),
          if (!compact)
            Positioned(
              top: 32,
              left: 28,
              child: Icon(
                Icons.auto_awesome,
                size: 28,
                color: Colors.white.withValues(alpha: .9),
              ),
            ),
          if (!compact)
            Positioned(
              bottom: 24,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .78),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Text(
                  'Looking for a loving home',
                  style: TextStyle(
                    color: appForest,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PetPhotoFallback extends StatelessWidget {
  const _PetPhotoFallback({required this.pet, required this.compact});

  final RescuePet pet;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(pet.emoji, style: TextStyle(fontSize: compact ? 83 : 150)),
    );
  }
}

class ImpactCard extends StatelessWidget {
  const ImpactCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFF1E8DA),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .7),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Icon(Icons.volunteer_activism, color: appForest),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Can’t adopt right now?',
                  style: TextStyle(
                    color: appInk,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Sharing a pet’s story helps them find home.',
                  style: TextStyle(color: appMuted, fontSize: 12),
                ),
              ],
            ),
          ),
          const Icon(Icons.arrow_forward_ios, size: 15, color: appForest),
        ],
      ),
    );
  }
}

class BrandMark extends StatelessWidget {
  const BrandMark({this.compact = false, super.key});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: compact ? 38 : 46,
          height: compact ? 38 : 46,
          decoration: BoxDecoration(
            color: appForest,
            borderRadius: BorderRadius.circular(compact ? 13 : 16),
          ),
          child: Icon(Icons.pets, color: Colors.white, size: compact ? 21 : 25),
        ),
        const SizedBox(width: 10),
        Text(
          'kindred',
          style: TextStyle(
            color: appForest,
            fontSize: compact ? 20 : 23,
            fontWeight: FontWeight.w800,
            letterSpacing: -.7,
          ),
        ),
      ],
    );
  }
}

class PageHeading extends StatelessWidget {
  const PageHeading({required this.title, required this.subtitle, super.key});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: appInk,
            fontSize: 28,
            fontWeight: FontWeight.w800,
            letterSpacing: -.7,
          ),
        ),
        const SizedBox(height: 5),
        Text(subtitle, style: const TextStyle(color: appMuted)),
      ],
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        color: appInk,
        fontSize: 19,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class PetTag extends StatelessWidget {
  const PetTag({required this.icon, required this.label, super.key});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF0E8),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: appForest),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              color: appForest,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class ProfileAction extends StatelessWidget {
  const ProfileAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
    super.key,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(17),
      child: ListTile(
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17)),
        leading: Icon(icon, color: appForest),
        title: Text(
          title,
          style: const TextStyle(color: appInk, fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(color: appMuted, fontSize: 12),
        ),
        trailing: const Icon(Icons.chevron_right, color: appMuted),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    required this.icon,
    required this.title,
    required this.message,
    super.key,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 46, horizontal: 20),
      child: Column(
        children: [
          Icon(icon, size: 42, color: appLeaf),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              color: appInk,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: appMuted),
          ),
        ],
      ),
    );
  }
}
