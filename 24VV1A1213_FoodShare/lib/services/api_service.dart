import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/donation.dart';

class ApiService {
  static const String baseUrl =
      'http://localhost:8080/foodshare_api';

  // ============================================================
  // GET DONATIONS
  // ============================================================

  static Future<List<Donation>> getDonations() async {
    final response = await http.get(
      Uri.parse('$baseUrl/get_donations.php'),
    );

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);

      return data.map((item) {
        return Donation(
          id: item['id'].toString(),
          foodName: item['food_name'] ?? '',
          quantity: item['quantity'] ?? '',
          location: item['location'] ?? '',
          description: item['description'] ?? '',
          donorName: item['donor_name'] ?? '',
          status: item['status'] ?? 'Available',
        );
      }).toList();
    } else {
      throw Exception(
        'Failed to load donations',
      );
    }
  }

  // ============================================================
  // ADD DONATION
  // ============================================================

  static Future<bool> addDonation({
    required String foodName,
    required String quantity,
    required String location,
    required String description,
    required String donorName,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/add_donation.php'),
      body: {
        'food_name': foodName,
        'quantity': quantity,
        'location': location,
        'description': description,
        'donor_name': donorName,
      },
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);

      return data['success'] == true;
    } else {
      throw Exception(
        'Failed to add donation',
      );
    }
  }
}