import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'auth_service.dart';
import 'donate_screen.dart';
import 'donation_history_screen.dart';
import 'profile_screen.dart';
import 'notification_screen.dart';
import 'receive_screen.dart';
import 'community_impact_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String userName = 'User';

  @override
  void initState() {
    super.initState();
    loadUserData();
  }

  Future<void> loadUserData() async {
    try {
      final data = await AuthService.getUserProfile();

      if (data != null && mounted) {
        setState(() {
          userName = data['name'] ?? 'User';
        });
      }
    } catch (e) {
      print('Error loading user data: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,

      // ==========================================
      // APP BAR
      // ==========================================

      appBar: AppBar(
  backgroundColor: Colors.transparent,
  elevation: 0,

  title: const Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        'VastraDaan',
        style: TextStyle(
          fontWeight: FontWeight.bold,
          color: AppTheme.primaryColor,
        ),
      ),
      Text(
        'Share Clothes. Spread Hope.',
        style: TextStyle(
          fontSize: 11,
          color: AppTheme.secondaryTextColor,
        ),
      ),
    ],
  ),

  actions: [
    IconButton(
  onPressed: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const NotificationScreen(),
      ),
    );
  },
  icon: const Icon(
    Icons.notifications_none_rounded,
    color: AppTheme.primaryColor,
  ),
),

    Padding(
  padding: const EdgeInsets.only(right: 12),
  child: GestureDetector(
    onTap: () {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const ProfileScreen(),
        ),
      );
    },
    child: const CircleAvatar(
      radius: 20,
      backgroundColor: AppTheme.softPink,
      child: Icon(
        Icons.person_outline,
        color: AppTheme.primaryColor,
      ),
    ),
  ),
),
  ],
),

      // ==========================================
      // BODY
      // ==========================================

      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [

            // ====================================
            // GREETING
            // ====================================

            Text(
  'Hello, $userName! 👋',
  style: const TextStyle(
    fontSize: 27,
    fontWeight: FontWeight.bold,
    color: AppTheme.textColor,
  ),
),

            const SizedBox(height: 5),

            const Text(
              'Ready to spread some hope today?',
              style: TextStyle(
                fontSize: 15,
                color: AppTheme.secondaryTextColor,
              ),
            ),

            const SizedBox(height: 22),

            // ====================================
            // MAIN DONATION CARD
            // ====================================

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),

              decoration: BoxDecoration(
                color: AppTheme.primaryColor,
                borderRadius: BorderRadius.circular(25),

                boxShadow: [
                  BoxShadow(
                    color:
                        AppTheme.primaryColor.withOpacity(0.20),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),

              child: Row(
                children: [

                  // LEFT CONTENT
                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,

                      children: [

                        const Text(
                          'Give Clothes\nA Second Life 👕',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 23,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 10),

                        const Text(
                          'Donate clothes you no longer need and help someone in need.',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                            height: 1.4,
                          ),
                        ),

                        const SizedBox(height: 18),

                        ElevatedButton(
  onPressed: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const DonateScreen(),
      ),
    );
  },

                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                                AppTheme.secondaryColor,
                            foregroundColor:
                                AppTheme.primaryColor,

                            padding:
                                const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 12,
                            ),

                            minimumSize: Size.zero,
                          ),

                          child: const Text(
                            'Donate Now',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // RIGHT ICON
                  Container(
                    width: 90,
                    height: 90,

                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.12),
                      shape: BoxShape.circle,
                    ),

                    child: const Icon(
                      Icons.volunteer_activism,
                      size: 52,
                      color: AppTheme.secondaryColor,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 28),

            // ====================================
            // QUICK ACTIONS
            // ====================================

            const Text(
              'What would you like to do?',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppTheme.textColor,
              ),
            ),

            const SizedBox(height: 15),

            Row(
              children: [

                Expanded(
                  child:_actionCard(
  icon: Icons.checkroom_rounded,
  title: 'Donate',
  subtitle: 'Give clothes',
  color: AppTheme.orangeColor,
  onTap: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const DonateScreen(),
      ),
    );
  },
),
                ),

                const SizedBox(width: 14),

                Expanded(
                  child:_actionCard(
  icon: Icons.favorite_rounded,
  title: 'Receive',
  subtitle: 'Find clothes',
  color: AppTheme.successColor,
  onTap: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ReceiveScreen(),
      ),
    );
  },
),
                ),
              ],
            ),

            const SizedBox(height: 28),

            // ====================================
            // IMPACT
            // ====================================

            const Text(
              'Our Community Impact ❤️',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppTheme.textColor,
              ),
            ),

            const SizedBox(height: 15),

            Row(
              children: [

                Expanded(
                  child:_impactCard(
  number: '1,250+',
  label: 'Clothes Donated',
  icon: Icons.checkroom_outlined,
  onTap: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const CommunityImpactScreen(),
      ),
    );
  },
),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child:_impactCard(
  number: '680+',
  label: 'People Helped',
  icon: Icons.people_outline,
  onTap: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const CommunityImpactScreen(),
      ),
    );
  },
),
                ),
              ],
            ),

            const SizedBox(height: 28),

            // ====================================
            // HOW IT WORKS
            // ====================================

            const Text(
              'How VastraDaan Works',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppTheme.textColor,
              ),
            ),

            const SizedBox(height: 15),

            _workflowStep(
              number: '1',
              icon: Icons.volunteer_activism,
              title: 'Donate',
              description:
                  'Choose clothes you would like to donate.',
            ),

            _workflowStep(
              number: '2',
              icon: Icons.local_shipping_outlined,
              title: 'Collect',
              description:
                  'Arrange a convenient pickup or drop-off.',
            ),

            _workflowStep(
              number: '3',
              icon: Icons.inventory_2_outlined,
              title: 'Distribute',
              description:
                  'Donated clothes are sorted and distributed.',
            ),

            _workflowStep(
              number: '4',
              icon: Icons.favorite_rounded,
              title: 'Make an Impact',
              description:
                  'Your donation brings hope to someone.',
            ),

            const SizedBox(height: 18),

            // ====================================
            // CATEGORIES
            // ====================================

            const Text(
              'Explore Categories',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppTheme.textColor,
              ),
            ),

            const SizedBox(height: 15),

            SizedBox(
              height: 105,

              child: ListView(
                scrollDirection: Axis.horizontal,

                children: [
                 _categoryCard(
  icon: Icons.checkroom,
  title: 'Clothes',
  onTap: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const DonateScreen(
          initialCategory: 'Clothes',
        ),
      ),
    );
  },
),

_categoryCard(
  icon: Icons.child_care,
  title: 'Kids',
  onTap: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const DonateScreen(
          initialCategory: 'Kids',
        ),
      ),
    );
  },
),

_categoryCard(
  icon: Icons.ac_unit,
  title: 'Winter',
  onTap: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const DonateScreen(
          initialCategory: 'Winter',
        ),
      ),
    );
  },
),

_categoryCard(
  icon: Icons.woman,
  title: 'Women',
  onTap: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const DonateScreen(
          initialCategory: 'Women',
        ),
      ),
    );
  },
),
                ],
              ),
            ),

            const SizedBox(height: 25),

            // ====================================
            // MOTIVATIONAL CARD
            // ====================================

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),

              decoration: BoxDecoration(
                color: AppTheme.softPink,

                borderRadius: BorderRadius.circular(22),
              ),

              child: const Column(
                children: [

                  Text(
                    '“A small act of kindness can\nmake a big difference.”',
                    textAlign: TextAlign.center,

                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryColor,
                      height: 1.4,
                    ),
                  ),

                  SizedBox(height: 10),

                  Text(
                    'Together, we can give clothes a second life. 🌈',
                    textAlign: TextAlign.center,

                    style: TextStyle(
                      color: AppTheme.secondaryTextColor,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),

      // ==========================================
      // BOTTOM NAVIGATION
      // ==========================================

      bottomNavigationBar: NavigationBar(
  backgroundColor: Colors.white,
  selectedIndex: 0,

  indicatorColor: AppTheme.softPink,

  onDestinationSelected: (index) {
    if (index == 1) {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (context) => const DonateScreen(),
    ),
  );
}
  if (index == 2) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const DonationHistoryScreen(),
      ),
    );
  }

  if (index == 3) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ProfileScreen(),
      ),
    );
  }
},

  destinations: const [
    NavigationDestination(
      icon: Icon(Icons.home_outlined),
      selectedIcon: Icon(
        Icons.home,
        color: AppTheme.primaryColor,
      ),
      label: 'Home',
    ),

    NavigationDestination(
      icon: Icon(Icons.volunteer_activism_outlined),
      selectedIcon: Icon(
        Icons.volunteer_activism,
        color: AppTheme.primaryColor,
      ),
      label: 'Donate',
    ),

    NavigationDestination(
      icon: Icon(Icons.favorite_border),
      selectedIcon: Icon(
        Icons.favorite,
        color: AppTheme.primaryColor,
      ),
      label: 'My Donations',
    ),

    NavigationDestination(
      icon: Icon(Icons.person_outline),
      selectedIcon: Icon(
        Icons.person,
        color: AppTheme.primaryColor,
      ),
      label: 'Profile',
    ),
  ],
      ),
);
}

  // ==========================================
  // ACTION CARD
  // ==========================================

 Widget _actionCard({
  required IconData icon,
  required String title,
  required String subtitle,
  required Color color,
  VoidCallback? onTap,
}) {
   return GestureDetector(
  onTap: onTap,
  child: Container(
      padding: const EdgeInsets.all(17),

      decoration: BoxDecoration(
        color: Colors.white,

        borderRadius: BorderRadius.circular(20),

        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [

          Container(
            width: 48,
            height: 48,

            decoration: BoxDecoration(
              color: color.withOpacity(0.13),
              borderRadius: BorderRadius.circular(14),
            ),

            child: Icon(
              icon,
              color: color,
              size: 27,
            ),
          ),

          const SizedBox(height: 12),

          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),

          const SizedBox(height: 3),

          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 12,
              color: AppTheme.secondaryTextColor,
            ),
          ),
        ],
      ),
    ),
   );

  }

  // ==========================================
  // IMPACT CARD
  // ==========================================

 Widget _impactCard({
  required String number,
  required String label,
  required IconData icon,
  VoidCallback? onTap,
}) {
   return GestureDetector(
  onTap: onTap,
  child: Container(
      padding: const EdgeInsets.all(18),

      decoration: BoxDecoration(
        color: Colors.white,

        borderRadius: BorderRadius.circular(20),

        border: Border.all(
          color: AppTheme.softPink,
        ),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [

          Icon(
            icon,
            color: AppTheme.orangeColor,
            size: 28,
          ),

          const SizedBox(height: 10),

          Text(
            number,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: AppTheme.primaryColor,
            ),
          ),

          const SizedBox(height: 3),

          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: AppTheme.secondaryTextColor,
            ),
          ),
        ],
      ),
    ),
   );
  }

  // ==========================================
  // WORKFLOW STEP
  // ==========================================

  Widget _workflowStep({
    required String number,
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),

      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [

          Container(
            width: 48,
            height: 48,

            decoration: BoxDecoration(
              color: AppTheme.primaryColor,
              borderRadius: BorderRadius.circular(15),
            ),

            child: Icon(
              icon,
              color: AppTheme.secondaryColor,
              size: 25,
            ),
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [

                Text(
                  '$number. $title',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: AppTheme.textColor,
                  ),
                ),

                const SizedBox(height: 3),

                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppTheme.secondaryTextColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // CATEGORY CARD
  // ==========================================

 Widget _categoryCard({
  required IconData icon,
  required String title,
  VoidCallback? onTap,
}) {
    return GestureDetector(
  onTap: onTap,
  child: Container(
      width: 95,

      margin: const EdgeInsets.only(right: 12),

      decoration: BoxDecoration(
        color: Colors.white,

        borderRadius: BorderRadius.circular(18),

        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
          ),
        ],
      ),

      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,

        children: [

          Icon(
            icon,
            size: 32,
            color: AppTheme.primaryColor,
          ),

          const SizedBox(height: 8),

          Text(
            title,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    ),
    );
  }
}