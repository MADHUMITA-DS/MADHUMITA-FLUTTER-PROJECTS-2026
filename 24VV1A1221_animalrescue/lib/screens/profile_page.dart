import 'package:flutter/material.dart';
import 'package:animalrescue/models/animal_listing.dart';
import 'package:animalrescue/models/rescue_pet.dart';
import 'package:animalrescue/models/rescue_report.dart';
import 'package:animalrescue/screens/add_animal_page.dart';
import 'package:animalrescue/screens/admin_dashboard_page.dart';
import 'package:animalrescue/screens/report_rescue_page.dart';
import 'package:animalrescue/screens/rescue_reports_page.dart';
import 'package:animalrescue/theme/app_colors.dart';
import 'package:animalrescue/widgets/rescue_widgets.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({
    required this.userName,
    required this.userEmail,
    required this.listings,
    required this.reports,
    required this.onSignOut,
    required this.onAddAnimal,
    required this.onAddReport,
    required this.onReviewListing,
    super.key,
  });

  final String userName;
  final String userEmail;
  final List<AnimalListing> listings;
  final List<RescueReport> reports;
  final VoidCallback onSignOut;
  final Future<void> Function(RescuePet pet) onAddAnimal;
  final Future<void> Function(RescueReport report) onAddReport;
  final Future<void> Function(String listingId, ListingStatus status)
  onReviewListing;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        children: [
          const PageHeading(
            title: 'Your profile',
            subtitle: 'Thanks for being part of the rescue family.',
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 31,
                  backgroundColor: const Color(0xFFE3EEE5),
                  child: Text(
                    userName.isEmpty ? '?' : userName[0].toUpperCase(),
                    style: const TextStyle(
                      color: appForest,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        userName,
                        style: const TextStyle(
                          color: appInk,
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        userEmail,
                        style: const TextStyle(color: appMuted, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.edit_outlined, color: appMuted),
              ],
            ),
          ),
          const SizedBox(height: 23),
          const SectionTitle('Get involved'),
          const SizedBox(height: 10),
          ProfileAction(
            icon: Icons.volunteer_activism_outlined,
            title: 'Report an animal in need',
            subtitle: 'Share a location and tell us what happened',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ReportRescuePage(onSubmit: onAddReport),
              ),
            ),
          ),
          const SizedBox(height: 10),
          ProfileAction(
            icon: Icons.receipt_long_outlined,
            title: 'My rescue reports',
            subtitle: '${reports.length} reports saved on this device',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => RescueReportsPage(reports: reports),
              ),
            ),
          ),
          const SizedBox(height: 10),
          ProfileAction(
            icon: Icons.add_a_photo_outlined,
            title: 'Add an animal for adoption',
            subtitle: 'Submit animal details and a real photo for review',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => AddAnimalPage(onSubmit: onAddAnimal),
              ),
            ),
          ),
          const SizedBox(height: 10),
          ProfileAction(
            icon: Icons.dashboard_outlined,
            title: 'Admin dashboard',
            subtitle: 'Review animal listings · demo panel',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => AdminDashboardPage(
                  listings: listings,
                  onReview: onReviewListing,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          const ProfileAction(
            icon: Icons.info_outline,
            title: 'About Kindred',
            subtitle: 'Every animal deserves a safe home',
          ),
          const SizedBox(height: 26),
          OutlinedButton.icon(
            onPressed: onSignOut,
            icon: const Icon(Icons.logout),
            label: const Text('Log out'),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFFAD5149),
              side: const BorderSide(color: Color(0xFFEAD8D5)),
              minimumSize: const Size.fromHeight(52),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Kindred Animal Rescue · Demo app',
            textAlign: TextAlign.center,
            style: TextStyle(color: appMuted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
