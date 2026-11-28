import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../theme/app_theme.dart';
import 'auth_service.dart';

class DonationHistoryScreen extends StatelessWidget {
  const DonationHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = AuthService.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(
          child: Text('Please login first.'),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,

      appBar: AppBar(
        title: const Text(
          'My Donations',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: AppTheme.primaryColor,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),

      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('donations')
            .where('userId', isEqualTo: user.uid)
            .snapshots(),

        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return const Center(
              child: Text(
                'Unable to load donations.',
                style: TextStyle(
                  color: Colors.red,
                ),
              ),
            );
          }

          final donations = snapshot.data?.docs ?? [];

          if (donations.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.volunteer_activism_outlined,
                    size: 70,
                    color: AppTheme.primaryColor,
                  ),
                  SizedBox(height: 15),
                  Text(
                    'No donations yet',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 5),
                  Text(
                    'Your donated clothes will appear here.',
                    style: TextStyle(
                      color: AppTheme.secondaryTextColor,
                    ),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: donations.length,

            itemBuilder: (context, index) {
              final donation =
                  donations[index].data() as Map<String, dynamic>;

              final category =
                  donation['category'] ?? 'Clothes';

              final quantity =
                  donation['quantity'] ?? 0;

              final condition =
                  donation['condition'] ?? 'Good';

              final deliveryMethod =
                  donation['deliveryMethod'] ?? 'Pickup';

              final status =
                  donation['status'] ?? 'Pending';

              return Card(
                margin: const EdgeInsets.only(bottom: 15),
                elevation: 2,

                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),

                child: Padding(
                  padding: const EdgeInsets.all(18),

                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,

                    children: [

                      Row(
                        children: [
                          Container(
                            width: 50,
                            height: 50,

                            decoration: BoxDecoration(
                              color: AppTheme.softPink,
                              borderRadius:
                                  BorderRadius.circular(15),
                            ),

                            child: const Icon(
                              Icons.checkroom_rounded,
                              color: AppTheme.primaryColor,
                            ),
                          ),

                          const SizedBox(width: 14),

                          Expanded(
                            child: Text(
                              category,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),

                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),

                            decoration: BoxDecoration(
                              color: AppTheme.secondaryColor
                                  .withOpacity(0.25),
                              borderRadius:
                                  BorderRadius.circular(20),
                            ),

                            child: Text(
                              status,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.primaryColor,
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 15),

                      Text(
                        'Quantity: $quantity',
                        style: const TextStyle(
                          color: AppTheme.secondaryTextColor,
                        ),
                      ),

                      const SizedBox(height: 5),

                      Text(
                        'Condition: $condition',
                        style: const TextStyle(
                          color: AppTheme.secondaryTextColor,
                        ),
                      ),

                      const SizedBox(height: 5),

                      Text(
                        'Delivery: $deliveryMethod',
                        style: const TextStyle(
                          color: AppTheme.secondaryTextColor,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}