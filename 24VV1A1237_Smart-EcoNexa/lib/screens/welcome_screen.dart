import 'package:flutter/material.dart';

import 'explore_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  final Color green = const Color(0xFF2E7D32);

  Widget imageCard({
    required String image,
    required String title,
    required String description,
    required IconData icon,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Stack(
          children: [
            Image.asset(
              'lib/assets/images/$image',
              width: double.infinity,
              height: 260,
              fit: BoxFit.cover,
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.75),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 20,
              right: 20,
              bottom: 20,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Icon(icon, color: Colors.white, size: 32),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          description,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget actionCard({
    required String image,
    required String title,
    required IconData icon,
  }) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Stack(
            children: [
              Image.asset(
                'lib/assets/images/$image',
                height: 230,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.8),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 18,
                right: 18,
                bottom: 18,
                child: Row(
                  children: [
                    Icon(icon, color: Colors.white, size: 28),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final bool desktop = width >= 800;

    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            // ================= HERO =================
            SizedBox(
              height: desktop ? 650 : 600,
              width: double.infinity,
              child: Stack(
                children: [
                  Image.asset(
                    'lib/assets/images/hero.png',
                    width: double.infinity,
                    height: double.infinity,
                    fit: BoxFit.cover,
                  ),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.25),
                          Colors.black.withValues(alpha: 0.75),
                        ],
                      ),
                    ),
                  ),
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(25),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            'Smart EcoNexa',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 46,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Connecting Communities, Conserving Nature.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.white, fontSize: 20),
                          ),
                          const SizedBox(height: 20),
                          const Text(
                            'Together, we can protect our environment, connect people and create meaningful impact.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.white, fontSize: 16),
                          ),
                          const SizedBox(height: 30),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ================= WHY SMART ECONEXA =================
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 60),
              child: Column(
                children: [
                  const Text(
                    'Why Smart EcoNexa?',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 34, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Technology and community working together for nature.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                  const SizedBox(height: 35),

                  if (desktop)
                    Row(
                      children: [
                        actionCard(
                          image: 'protect_nature.png',
                          title: 'Protect Nature',
                          icon: Icons.eco,
                        ),
                        actionCard(
                          image: 'connect_people.png',
                          title: 'Connect People',
                          icon: Icons.people,
                        ),
                        actionCard(
                          image: 'create_impact.png',
                          title: 'Create Impact',
                          icon: Icons.public,
                        ),
                      ],
                    )
                  else
                    Column(
                      children: [
                        imageCard(
                          image: 'protect_nature.png',
                          title: 'Protect Nature',
                          description: 'Take meaningful steps to protect our natural world.',
                          icon: Icons.eco,
                        ),
                        imageCard(
                          image: 'connect_people.png',
                          title: 'Connect People',
                          description: 'Bring communities together for environmental action.',
                          icon: Icons.people,
                        ),
                        imageCard(
                          image: 'create_impact.png',
                          title: 'Create Impact',
                          description:
                              'Turn small actions into meaningful change.',
                          icon: Icons.public,
                        ),
                      ],
                    ),
                ],
              ),
            ),

            // ================= ENVIRONMENTAL ACTION =================
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 60),
              color: const Color(0xFFF1F8F2),
              child: Column(
                children: [
                  const Text(
                    'Environmental Action',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 34, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 25),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Image.asset(
                      'lib/assets/images/environmental_issue.png',
                      width: desktop ? 1000 : double.infinity,
                      height: desktop ? 450 : 300,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(height: 25),
                  const Text(
                    'See an issue. Report it. Take action.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),

            // ================= WHAT CAN YOU DO =================
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 60),
              child: Column(
                children: [
                  const Text(
                    'What Can You Do?',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 34, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 35),

                  if (desktop)
                    Row(
                      children: [
                        actionCard(
                          image: 'report_issue.png',
                          title: 'Report Issue',
                          icon: Icons.campaign,
                        ),
                        actionCard(
                          image: 'join_activity.png',
                          title: 'Join Activities',
                          icon: Icons.volunteer_activism,
                        ),
                        actionCard(
                          image: 'community_connect.png',
                          title: 'Connect People',
                          icon: Icons.groups,
                        ),
                      ],
                    )
                  else
                    Column(
                      children: [
                        imageCard(
                          image: 'report_issue.png',
                          title: 'Report Issue',
                          description: 'Help identify environmental problems around you.',
                          icon: Icons.campaign,
                        ),
                        imageCard(
                          image: 'join_activity.png',
                          title: 'Join Activities',
                          description: 'Participate in activities that create real impact.',
                          icon: Icons.volunteer_activism,
                        ),
                        imageCard(
                          image: 'community_connect.png',
                          title: 'Connect People',
                          description: 'Build connections with people who care about nature.',
                          icon: Icons.groups,
                        ),
                      ],
                    ),
                ],
              ),
            ),

            // ================= FINAL =================
            SizedBox(
              height: desktop ? 550 : 500,
              width: double.infinity,
              child: Stack(
                children: [
                  Image.asset(
                    'lib/assets/images/final_community.png',
                    width: double.infinity,
                    height: double.infinity,
                    fit: BoxFit.cover,
                  ),
                  Container(color: Colors.black.withValues(alpha: 0.45)),
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(25),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            'Small actions. Collective impact.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 36,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 20),
                          const Text(
                            'Be part of the change with Smart EcoNexa.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.white, fontSize: 18),
                          ),
                          const SizedBox(height: 30),
                          ElevatedButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const ExploreScreen(),
                                ),
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: green,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 30,
                                vertical: 15,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(30),
                              ),
                            ),
                            child: const Text(
                              'Explore Smart EcoNexa',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
