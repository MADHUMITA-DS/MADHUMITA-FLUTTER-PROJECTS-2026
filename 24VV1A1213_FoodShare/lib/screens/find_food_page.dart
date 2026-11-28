import 'package:flutter/material.dart';

import '../models/donation.dart';
import '../widgets/donation_card.dart';
import 'food_details_page.dart';

class FindFoodPage extends StatefulWidget {
  final List<Donation> donations;
  final List<FoodRequest> requests;
  final String userName;

  const FindFoodPage({
    super.key,
    required this.donations,
    required this.requests,
    required this.userName,
  });

  @override
  State<FindFoodPage> createState() => _FindFoodPageState();
}

class _FindFoodPageState extends State<FindFoodPage> {
  final TextEditingController searchController =
      TextEditingController();

  String searchText = '';

  @override
  void initState() {
    super.initState();

    searchController.addListener(() {
      setState(() {
        searchText = searchController.text.toLowerCase();
      });
    });
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  // ============================================================
  // FILTER FOOD
  // ============================================================

  List<Donation> get filteredFoods {
    if (searchText.trim().isEmpty) {
      return widget.donations;
    }

    return widget.donations.where((food) {
      return food.foodName.toLowerCase().contains(searchText) ||
          food.location.toLowerCase().contains(searchText) ||
          food.donorName.toLowerCase().contains(searchText);
    }).toList();
  }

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
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final foods = filteredFoods;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Find Food',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.green,
      ),

      body: Column(
        children: [
          // ======================================================
          // SEARCH BAR
          // ======================================================

          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: searchController,
              decoration: InputDecoration(
                hintText: 'Search food or location...',
                prefixIcon: const Icon(
                  Icons.search,
                  color: Colors.green,
                ),
                suffixIcon: searchText.isNotEmpty
                    ? IconButton(
                        onPressed: () {
                          searchController.clear();
                        },
                        icon: const Icon(Icons.clear),
                      )
                    : null,
                filled: true,
                fillColor: Colors.grey.shade100,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),

          // ======================================================
          // AVAILABLE COUNT
          // ======================================================

          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
            ),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Available Food',
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                Text(
                  '${foods.length} found',
                  style: const TextStyle(
                    color: Colors.green,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),

          // ======================================================
          // FOOD LIST
          // ======================================================

          Expanded(
            child: foods.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(30),
                      child: Column(
                        mainAxisAlignment:
                            MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.no_food,
                            size: 70,
                            color: Colors.grey.shade400,
                          ),

                          const SizedBox(height: 15),

                          const Text(
                            'No food found',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          const SizedBox(height: 8),

                          const Text(
                            'Try searching with another food name or location.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 5,
                    ),
                    itemCount: foods.length,
                    itemBuilder: (context, index) {
                      final donation = foods[index];

                      return DonationCard(
                        donation: donation,
                        onDetails: () {
                          openFoodDetails(donation);
                        },
                        onRequest: () {
                          requestFood(donation);
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}