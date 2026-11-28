import 'package:flutter/material.dart';
import 'challenge_details_screen.dart';

class ChallengesScreen extends StatelessWidget {
  final Function(String, String, int) onChallengeCompleted;

  const ChallengesScreen({
    super.key,
    required this.onChallengeCompleted,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F9F5),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Eco Challenges',
          style: TextStyle(
            color: Colors.green,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Choose Your Challenge 🌱',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              'Complete eco-friendly activities and earn points.',
              style: TextStyle(
                color: Colors.grey,
                fontSize: 15,
              ),
            ),

            const SizedBox(height: 25),

            _challengeCard(
              context: context,
              challengeId: 'save_water',
              icon: Icons.water_drop,
              iconColor: Colors.blue,
              title: 'Save Water',
              description:
                  'Reduce water wastage by taking shorter showers and closing taps when not needed.',
              points: 50,
            ),

            const SizedBox(height: 16),

            _challengeCard(
              context: context,
              challengeId: 'reduce_plastic',
              icon: Icons.delete_outline,
              iconColor: Colors.orange,
              title: 'Reduce Plastic',
              description:
                  'Avoid single-use plastic items and carry a reusable bottle or bag.',
              points: 40,
            ),

            const SizedBox(height: 16),

            _challengeCard(
              context: context,
              challengeId: 'walk_instead',
              icon: Icons.directions_walk,
              iconColor: Colors.green,
              title: 'Walk Instead',
              description:
                  'Walk or cycle for short-distance trips instead of using a vehicle.',
              points: 60,
            ),

            const SizedBox(height: 16),

            _challengeCard(
              context: context,
              challengeId: 'save_electricity',
              icon: Icons.lightbulb_outline,
              iconColor: Colors.amber,
              title: 'Save Electricity',
              description:
                  'Switch off lights and electronic devices when they are not being used.',
              points: 30,
            ),

            const SizedBox(height: 16),

            _challengeCard(
              context: context,
              challengeId: 'recycle_today',
              icon: Icons.recycling,
              iconColor: Colors.teal,
              title: 'Recycle Today',
              description:
                  'Separate recyclable waste from regular household waste.',
              points: 45,
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _challengeCard({
    required BuildContext context,
    required String challengeId,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String description,
    required int points,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  icon,
                  color: iconColor,
                  size: 30,
                ),
              ),

              const SizedBox(width: 15),

              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              Text(
                '+$points pts',
                style: const TextStyle(
                  color: Colors.green,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          Text(
            description,
            style: const TextStyle(
              color: Colors.grey,
              fontSize: 14,
              height: 1.5,
            ),
          ),

          const SizedBox(height: 16),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () async {
                final completed = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ChallengeDetailsScreen(
                      title: title,
                      description: description,
                      points: points,
                      icon: icon,
                      iconColor: iconColor,
                    ),
                  ),
                );

                if (completed == true) {
                  onChallengeCompleted(
                    challengeId,
                    title,
                    points,
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  vertical: 13,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Start Challenge',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}