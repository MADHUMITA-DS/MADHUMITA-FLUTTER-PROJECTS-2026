import 'package:flutter/material.dart';

import 'module_screen.dart';
import 'eco_challenges_screen.dart';
import 'people_connections_screen.dart';

enum DiscoveryDestination { people, clubs, challenges }

class DiscoveryScreen extends StatelessWidget {
  final DiscoveryDestination destination;
  final int userId;
  final String userName;

  const DiscoveryScreen({
    super.key,
    required this.destination,
    required this.userId,
    required this.userName,
  });

  String get title => switch (destination) {
    DiscoveryDestination.people => 'People & Community',
    DiscoveryDestination.clubs => 'Clubs & Communities',
    DiscoveryDestination.challenges => 'Eco Challenges',
  };

  String get subtitle => switch (destination) {
    DiscoveryDestination.people =>
      'Meet people who care about the places you call home.',
    DiscoveryDestination.clubs =>
      'Find a focused community and grow your local impact.',
    DiscoveryDestination.challenges =>
      'Turn small daily actions into visible progress.',
  };

  IconData get icon => switch (destination) {
    DiscoveryDestination.people => Icons.groups_rounded,
    DiscoveryDestination.clubs => Icons.forest_rounded,
    DiscoveryDestination.challenges => Icons.emoji_events_rounded,
  };

  List<Map<String, dynamic>> get items => switch (destination) {
    DiscoveryDestination.people => [
      {
        'title': 'Local Eco Leaders',
        'subtitle': 'Connect with volunteers making change nearby.',
        'icon': Icons.public_rounded,
        'color': const Color(0xFF1976D2),
      },
      {
        'title': 'Nature Explorers',
        'subtitle': 'Share trails, ideas and outdoor experiences.',
        'icon': Icons.hiking_rounded,
        'color': const Color(0xFF00897B),
      },
      {
        'title': 'Community Organisers',
        'subtitle': 'Find collaborators for your next initiative.',
        'icon': Icons.handshake_rounded,
        'color': const Color(0xFFEF6C00),
      },
    ],
    DiscoveryDestination.clubs => [
      {
        'title': 'Nature & Forest',
        'subtitle': 'Protect forests and green spaces together.',
        'icon': Icons.park_rounded,
        'color': const Color(0xFF2E7D32),
      },
      {
        'title': 'Water Guardians',
        'subtitle': 'Promote clean and healthy water.',
        'icon': Icons.water_drop_rounded,
        'color': const Color(0xFF0277BD),
      },
      {
        'title': 'Zero Waste',
        'subtitle': 'Build a cleaner, low-waste community.',
        'icon': Icons.recycling_rounded,
        'color': const Color(0xFFEF6C00),
      },
    ],
    DiscoveryDestination.challenges => [
      {
        'title': 'Plastic-Free Week',
        'subtitle': 'Replace single-use plastics with better choices.',
        'icon': Icons.no_drinks_rounded,
        'color': const Color(0xFF7B1FA2),
      },
      {
        'title': 'Green Commute',
        'subtitle': 'Choose walking, cycling or shared transport.',
        'icon': Icons.directions_bike_rounded,
        'color': const Color(0xFF00897B),
      },
      {
        'title': 'Clean Water Mission',
        'subtitle': 'Help keep local waterways healthy.',
        'icon': Icons.water_rounded,
        'color': const Color(0xFF1565C0),
      },
    ],
  };

  @override
  Widget build(BuildContext context) {
    switch (destination) {
      case DiscoveryDestination.people:
        return PeopleConnectionsScreen(userId: userId, userName: userName);

      case DiscoveryDestination.clubs:
        return ModuleScreen(
          module: EcoModule.clubs,
          userId: userId,
          userName: userName,
        );

      case DiscoveryDestination.challenges:
        return EcoChallengesScreen(userId: userId, userName: userName);
    }
  }
}
