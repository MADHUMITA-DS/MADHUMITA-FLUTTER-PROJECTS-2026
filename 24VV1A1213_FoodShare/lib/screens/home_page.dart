import 'package:flutter/material.dart';

import '../models/donation.dart';
import '../services/api_service.dart';
import '../widgets/donation_card.dart';
import 'food_details_page.dart';

class HomePage extends StatefulWidget {
  final List<Donation> donations;
  final List<FoodRequest> requests;
  final String userName;

  const HomePage({
    super.key,
    required this.donations,
    required this.requests,
    required this.userName,
  });

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  // ============================================================
  // OPEN FOOD DETAILS
  // ============================================================

  void openFoodDetails(Donation donation) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => FoodDetailsPage(
          donation: donation,
          userName: widget.userName,
          requests: widget.requests,
        ),
      ),
    ).then((_) {
      setState(() {});
    });
  }

  // ============================================================
  // REQUEST FOOD
  // ============================================================

  void requestFood(Donation donation) {
    if (donation.status != 'Available') {
      return;
    }

    setState(() {
      donation.status = 'Requested';

      widget.requests.add(
        FoodRequest(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          foodName: donation.foodName,
          requesterName: widget.userName,
          location: donation.location,
        ),
      );
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${donation.foodName} request sent successfully ❤️',
        ),
        backgroundColor: Colors.green,
      ),
    );
  }

  // ============================================================
  // DONATE FOOD
  // ============================================================

  void donateFood() {
    final foodController = TextEditingController();
    final quantityController = TextEditingController();
    final locationController = TextEditingController();
    final descriptionController = TextEditingController();

    final pageContext = context;

    showDialog(
      context: context,
      builder: (dialogContext) {
        bool isSaving = false;

        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text(
                'Donate Food',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),

              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: foodController,
                      decoration: InputDecoration(
                        labelText: 'Food Name',
                        prefixIcon: const Icon(
                          Icons.restaurant,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    TextField(
                      controller: quantityController,
                      decoration: InputDecoration(
                        labelText: 'Quantity',
                        prefixIcon: const Icon(
                          Icons.restaurant_menu,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    TextField(
                      controller: locationController,
                      decoration: InputDecoration(
                        labelText: 'Location',
                        prefixIcon: const Icon(
                          Icons.location_on_outlined,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    TextField(
                      controller: descriptionController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        labelText: 'Description',
                        prefixIcon: const Icon(
                          Icons.description_outlined,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              actions: [
                TextButton(
                  onPressed: isSaving
                      ? null
                      : () {
                          Navigator.pop(dialogContext);
                        },
                  child: const Text('Cancel'),
                ),

                ElevatedButton(
                  onPressed: isSaving
                      ? null
                      : () async {
                          // -----------------------------
                          // VALIDATION
                          // -----------------------------

                          if (foodController.text.trim().isEmpty ||
                              quantityController.text.trim().isEmpty ||
                              locationController.text.trim().isEmpty) {
                            ScaffoldMessenger.of(pageContext).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Please fill all required fields',
                                ),
                              ),
                            );
                            return;
                          }

                          // -----------------------------
                          // SHOW LOADING
                          // -----------------------------

                          setDialogState(() {
                            isSaving = true;
                          });

                          try {
                            // -----------------------------
                            // SAVE TO MYSQL
                            // -----------------------------

                            final success = await ApiService.addDonation(
                              foodName: foodController.text.trim(),
                              quantity: quantityController.text.trim(),
                              location: locationController.text.trim(),
                              description:
                                  descriptionController.text.trim(),
                              donorName: widget.userName,
                            );

                            if (!success) {
                              throw Exception(
                                'Donation was not saved',
                              );
                            }

                            // -----------------------------
                            // ADD TO CURRENT HOME LIST
                            // -----------------------------

                            final newDonation = Donation(
                              id: DateTime.now()
                                  .millisecondsSinceEpoch
                                  .toString(),
                              foodName: foodController.text.trim(),
                              quantity: quantityController.text.trim(),
                              location: locationController.text.trim(),
                              description:
                                  descriptionController.text.trim(),
                              donorName: widget.userName,
                              status: 'Available',
                            );

                            if (!mounted) return;

                            setState(() {
                              widget.donations.insert(
                                0,
                                newDonation,
                              );
                            });

                            // -----------------------------
                            // CLOSE DIALOG
                            // -----------------------------

                            Navigator.pop(dialogContext);

                            // -----------------------------
                            // SUCCESS MESSAGE
                            // -----------------------------

                            ScaffoldMessenger.of(pageContext).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Food donated successfully! ❤️',
                                ),
                                backgroundColor: Colors.green,
                              ),
                            );
                          } catch (e) {
                            if (!mounted) return;

                            setDialogState(() {
                              isSaving = false;
                            });

                            ScaffoldMessenger.of(pageContext).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Failed to save donation. Please try again.',
                                ),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        },

                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                  ),

                  child: isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Donate'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'FoodShare',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.green,
        actions: [
          IconButton(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'No new notifications',
                  ),
                ),
              );
            },
            icon: const Icon(
              Icons.notifications,
              color: Colors.white,
            ),
          ),

          IconButton(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Profile option selected',
                  ),
                ),
              );
            },
            icon: const Icon(
              Icons.person,
              color: Colors.white,
            ),
          ),
        ],
      ),

      // ==========================================================
      // BODY
      // ==========================================================

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ======================================================
            // WELCOME BANNER
            // ======================================================

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Colors.green,
                    Color(0xFF66BB6A),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Share Food,',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),

                  Text(
                    'Spread Happiness ❤️',
                    style: TextStyle(
                      fontSize: 22,
                      color: Colors.white,
                    ),
                  ),

                  SizedBox(height: 10),

                  Text(
                    'Your extra food can become someone\'s meal.',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 25),

            // ======================================================
            // STAT CARDS
            // ======================================================

            Row(
              children: [
                _statCard(
                  Icons.restaurant,
                  '120',
                  'Meals',
                ),

                const SizedBox(width: 10),

                _statCard(
                  Icons.people,
                  '45',
                  'Donors',
                ),

                const SizedBox(width: 10),

                _statCard(
                  Icons.favorite,
                  '80',
                  'Received',
                ),
              ],
            ),

            const SizedBox(height: 28),

            // ======================================================
            // SECTION TITLE
            // ======================================================

            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Available Food Donations',
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                Text(
                  '${widget.donations.length} available',
                  style: const TextStyle(
                    color: Colors.green,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 15),

            // ======================================================
            // DONATION CARDS
            // ======================================================

            if (widget.donations.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(30),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Column(
                  children: [
                    Icon(
                      Icons.no_food,
                      size: 60,
                      color: Colors.grey,
                    ),

                    SizedBox(height: 12),

                    Text(
                      'No food donations available',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              )
            else
              ...widget.donations.map(
                (donation) => DonationCard(
                  donation: donation,

                  onDetails: () {
                    openFoodDetails(donation);
                  },

                  onRequest: () {
                    requestFood(donation);
                  },
                ),
              ),
          ],
        ),
      ),

      // ==========================================================
      // DONATE FOOD BUTTON
      // ==========================================================

      floatingActionButton:
          FloatingActionButton.extended(
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        onPressed: donateFood,
        icon: const Icon(Icons.add),
        label: const Text('Donate Food'),
      ),
    );
  }

  // ============================================================
  // STAT CARD
  // ============================================================

  Widget _statCard(
    IconData icon,
    String number,
    String label,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(
          vertical: 16,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.15),
              blurRadius: 8,
            ),
          ],
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: Colors.green,
              size: 28,
            ),

            const SizedBox(height: 6),

            Text(
              number,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),

            Text(
              label,
              style: const TextStyle(
                color: Colors.grey,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}