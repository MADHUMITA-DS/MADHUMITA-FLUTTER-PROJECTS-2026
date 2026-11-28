import 'package:flutter/material.dart';

class AppColors {
  static const Color primary = Color(0xFF3F51B5);
  static const Color primaryDark = Color(0xFF303F9F);
  static const Color primaryLight = Color(0xFFC5CAE9);
  static const Color accent = Color(0xFF536DFE);
  static const Color background = Color(0xFFF5F7FA);
  static const Color cardBackground = Colors.white;
  static const Color textPrimary = Color(0xFF212121);
  static const Color textSecondary = Color(0xFF757575);
  static const Color textHint = Color(0xFFBDBDBD);
  static const Color divider = Color(0xFFE0E0E0);
  static const Color success = Color(0xFF4CAF50);
  static const Color warning = Color(0xFFFF9800);
  static const Color error = Color(0xFFF44336);
  static const Color available = Color(0xFF4CAF50);
  static const Color occupied = Color(0xFFF44336);
  static const Color reserved = Color(0xFFFF9800);
  static const Color selected = Color(0xFF3F51B5);
}

class AppStrings {
  static const String appName = 'Smart Parking';
  static const String tagline = 'Park Smarter, Not Harder';

  // Splash
  static const String splashTitle = 'Smart Parking';
  static const String splashSubtitle = 'Park Smarter, Not Harder';

  // Onboarding
  static const String onboardingTitle1 = 'Find Parking Easily';
  static const String onboardingDesc1 =
      'Discover nearby parking locations with real-time availability and smart recommendations.';
  static const String onboardingTitle2 = 'Reserve Your Spot';
  static const String onboardingDesc2 =
      'Book and pay for your parking slot in advance. No more circling around looking for space.';
  static const String onboardingTitle3 = 'AI-Powered Assistance';
  static const String onboardingDesc3 =
      'Get intelligent parking suggestions powered by AI based on your preferences and habits.';

  // Auth
  static const String login = 'Login';
  static const String register = 'Register';
  static const String email = 'Email';
  static const String password = 'Password';
  static const String name = 'Full Name';
  static const String phone = 'Phone Number';
  static const String forgotPassword = 'Forgot Password?';
  static const String dontHaveAccount = "Don't have an account?";
  static const String alreadyHaveAccount = 'Already have an account?';
  static const String loginSuccess = 'Login successful!';
  static const String registerSuccess = 'Account created!';

  // Navigation
  static const String home = 'Home';
  static const String search = 'Search';
  static const String bookings = 'Bookings';
  static const String notifications = 'Notifications';
  static const String profile = 'Profile';

  // Parking
  static const String nearbyParking = 'Nearby Parking';
  static const String viewAll = 'View All';
  static const String parkingDetails = 'Parking Details';
  static const String selectSlot = 'Select Slot';
  static const String availableSlots = 'Available Slots';
  static const String totalSlots = 'Total Slots';
  static const String pricePerHour = 'Price / hour';
  static const String perHour = '/hr';
  static const String km = 'km';
  static const String open = 'Open';
  static const String closed = 'Closed';
  static const String available = 'Available';
  static const String occupied = 'Occupied';
  static const String selected = 'Selected';

  // Booking
  static const String bookNow = 'Book Now';
  static const String continueBooking = 'Continue Booking';
  static const String bookingSummary = 'Booking Summary';
  static const String proceedToPayment = 'Proceed to Payment';
  static const String bookingConfirmed = 'Booking Confirmed!';
  static const String viewBooking = 'View Booking';
  static const String backToHome = 'Back to Home';
  static const String bookingHistory = 'Booking History';
  static const String upcoming = 'Upcoming';
  static const String active = 'Active';
  static const String completed = 'Completed';
  static const String cancelled = 'Cancelled';

  // Payment
  static const String selectPayment = 'Select Payment Method';
  static const String payNow = 'Pay Now';
  static const String totalAmount = 'Total Amount';
  static const String tax = 'Service Fee';
  static const String upi = 'UPI';
  static const String card = 'Credit / Debit Card';
  static const String cash = 'Cash';
  static const String wallet = 'Wallet';

  // AI
  static const String aiAssistant = 'AI Parking Assistant';
  static const String askAnything = 'Ask anything about parking...';
  static const String suggestedQuestions = 'Suggested Questions';

  // Profile
  static const String settings = 'Settings';
  static const String logout = 'Logout';
  static const String help = 'Help & Support';
  static const String about = 'About';
  static const String darkMode = 'Dark Mode';
  static const String notificationsEnabled = 'Notifications';
  static const String language = 'Language';

  // Empty states
  static const String noBookings = 'No bookings yet';
  static const String noNotifications = 'No notifications';
  static const String noResults = 'No results found';

  // Admin
  static const String adminPanel = 'Admin Panel';
  static const String dashboard = 'Dashboard';
}

class AppDurations {
  static const Duration splash = Duration(seconds: 2);
  static const Duration pageTransition = Duration(milliseconds: 300);
  static const Duration animation = Duration(milliseconds: 250);
}

class AppNumbers {
  static const double paddingSmall = 8.0;
  static const double paddingMedium = 16.0;
  static const double paddingLarge = 24.0;
  static const double radiusSmall = 8.0;
  static const double radiusMedium = 12.0;
  static const double radiusLarge = 16.0;
  static const double cardElevation = 1.0;
  static const double iconSize = 24.0;
  static const double iconSizeLarge = 48.0;
}
