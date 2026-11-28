import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../widgets/common/app_logo.dart';
import '../../widgets/common/page_layout.dart';

/// Information about the app, the project and how to get in touch.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('About App')),
      body: SafeArea(
        child: PageLayout(
          maxWidth: 620,
          children: [
            const SizedBox(height: 10),
            const Center(child: AppLogo(size: 96)),
            const SizedBox(height: 18),
            const Text(
              'Recycling Tracker',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppTheme.primaryGreen,
              ),
            ),
            const SizedBox(height: 6),
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.softGreen,
                  borderRadius: BorderRadius.circular(30),
                ),
                child: const Text(
                  'Version 1.0.0 (1)',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primaryGreen,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: const Text(
                  'Recycling Tracker helps users track recyclable waste, request '
                  'waste collection and monitor recycling progress in their area.',
                  style: TextStyle(
                    fontSize: 14.5,
                    color: AppTheme.textDark,
                    height: 1.45,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            const _AboutCard(
              icon: Icons.eco_outlined,
              title: 'About the project',
              body:
                  'Recycling Tracker is a student project that shows how a '
                  'city waste management app can work for both citizens and '
                  'administrators. Users add the waste they recycle, earn '
                  'points and request free door-to-door pickups. Admins manage '
                  'users, areas, collection buses and verify every waste entry. '
                  'This demo version uses local sample data only.',
            ),
            const SizedBox(height: 14),
            const _AboutCard(
              icon: Icons.storage_outlined,
              title: 'Data & privacy',
              body:
                  'All data in this build is dummy data stored in memory on '
                  'your device. No server, no database and no tracking of '
                  'personal information is used.',
            ),
            const SizedBox(height: 14),
            const _AboutCard(
              icon: Icons.contact_mail_outlined,
              title: 'Contact information',
              body:
                  'Email: support@recyclingtracker.app\n'
                  'Phone: +91 98765 43210\n'
                  'Office: Municipal Recycling Office, Ward 4',
            ),
            const SizedBox(height: 14),
            const _AboutCard(
              icon: Icons.groups_outlined,
              title: 'Made with',
              body: 'Flutter and Dart, using Material 3 design.',
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _AboutCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;

  const _AboutCard({
    required this.icon,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: AppTheme.primaryGreen, size: 20),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textDark,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              body,
              style: const TextStyle(
                fontSize: 14,
                color: AppTheme.textGrey,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
