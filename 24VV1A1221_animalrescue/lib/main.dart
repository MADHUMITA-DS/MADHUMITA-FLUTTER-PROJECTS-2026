import 'package:flutter/material.dart';
import 'package:animalrescue/models/animal_listing.dart';
import 'package:animalrescue/models/rescue_pet.dart';
import 'package:animalrescue/models/rescue_report.dart';
import 'package:animalrescue/screens/auth_page.dart';
import 'package:animalrescue/screens/explore_page.dart';
import 'package:animalrescue/screens/home_page.dart';
import 'package:animalrescue/screens/profile_page.dart';
import 'package:animalrescue/screens/saved_page.dart';
import 'package:animalrescue/services/animal_rescue_database.dart';
import 'package:animalrescue/theme/app_colors.dart';

void main() {
  runApp(const AnimalRescueApp());
}

class AnimalRescueApp extends StatelessWidget {
  const AnimalRescueApp({this.database, super.key});

  final AnimalRescueDatabase? database;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Kindred — Animal Rescue',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: appCream,
        colorScheme: ColorScheme.fromSeed(
          seedColor: appForest,
          primary: appForest,
          surface: appCream,
        ),
        fontFamily: 'Roboto',
        appBarTheme: const AppBarTheme(
          backgroundColor: appCream,
          foregroundColor: appInk,
          elevation: 0,
          centerTitle: false,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 17,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFFE9E9E2)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: appLeaf, width: 1.5),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Colors.redAccent),
          ),
        ),
      ),
      home: RescueRoot(database: database),
    );
  }
}

class RescueRoot extends StatefulWidget {
  const RescueRoot({this.database, super.key});

  final AnimalRescueDatabase? database;

  @override
  State<RescueRoot> createState() => _RescueRootState();
}

class _RescueRootState extends State<RescueRoot> {
  bool _signedIn = false;
  bool _isLoading = true;
  String _userName = '';
  String _userEmail = '';
  String? _databaseError;
  late AnimalRescueDatabase _database;
  final Set<String> _favorites = {};
  final List<AnimalListing> _listings = [];
  final List<RescueReport> _reports = [];

  @override
  void initState() {
    super.initState();
    _loadDatabase();
  }

  Future<void> _loadDatabase() async {
    setState(() {
      _isLoading = true;
      _databaseError = null;
    });
    try {
      final database = widget.database ?? await AnimalRescueDatabase.open();
      final listings = await database.loadListings();
      final reports = await database.loadReports();
      if (!mounted) return;
      setState(() {
        _database = database;
        _listings
          ..clear()
          ..addAll(listings);
        _reports
          ..clear()
          ..addAll(reports);
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _databaseError = error.toString();
        _isLoading = false;
      });
    }
  }

  void _signIn(String name, String email) {
    setState(() {
      _userName = name;
      _userEmail = email;
      _signedIn = true;
    });
  }

  void _signOut() {
    setState(() {
      _signedIn = false;
    });
  }

  void _toggleFavorite(String petId) {
    setState(() {
      if (!_favorites.add(petId)) {
        _favorites.remove(petId);
      }
    });
  }

  Future<void> _addAnimal(RescuePet pet) async {
    final listing = AnimalListing(pet: pet, submittedBy: _userName);
    await _database.saveListing(listing);
    if (!mounted) return;
    setState(() {
      _listings.insert(0, listing);
    });
  }

  Future<void> _addReport(RescueReport report) async {
    await _database.saveReport(report);
    if (!mounted) return;
    setState(() => _reports.insert(0, report));
  }

  Future<void> _reviewListing(String listingId, ListingStatus status) async {
    final index = _listings.indexWhere(
      (listing) => listing.pet.id == listingId,
    );
    if (index < 0) return;
    final updatedListing = _listings[index].copyWith(status: status);
    await _database.saveListing(updatedListing);
    if (!mounted) return;
    setState(() {
      _listings[index] = updatedListing;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_databaseError != null) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Could not open the local database.',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(_databaseError!, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _loadDatabase,
                  child: const Text('Try again'),
                ),
              ],
            ),
          ),
        ),
      );
    }
    if (!_signedIn) {
      return AuthPage(onSignedIn: _signIn);
    }
    return RescueShell(
      userName: _userName,
      userEmail: _userEmail,
      favorites: _favorites,
      listings: _listings,
      reports: _reports,
      onToggleFavorite: _toggleFavorite,
      onAddAnimal: _addAnimal,
      onAddReport: _addReport,
      onReviewListing: _reviewListing,
      onSignOut: _signOut,
    );
  }
}

class RescueShell extends StatefulWidget {
  const RescueShell({
    required this.userName,
    required this.userEmail,
    required this.favorites,
    required this.listings,
    required this.reports,
    required this.onToggleFavorite,
    required this.onAddAnimal,
    required this.onAddReport,
    required this.onReviewListing,
    required this.onSignOut,
    super.key,
  });

  final String userName;
  final String userEmail;
  final Set<String> favorites;
  final List<AnimalListing> listings;
  final List<RescueReport> reports;
  final ValueChanged<String> onToggleFavorite;
  final Future<void> Function(RescuePet pet) onAddAnimal;
  final Future<void> Function(RescueReport report) onAddReport;
  final Future<void> Function(String listingId, ListingStatus status)
  onReviewListing;
  final VoidCallback onSignOut;

  @override
  State<RescueShell> createState() => _RescueShellState();
}

class _RescueShellState extends State<RescueShell> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final pets = [
      ...rescuePets,
      ...widget.listings
          .where((listing) => listing.status == ListingStatus.approved)
          .map((listing) => listing.pet),
    ];
    final pages = [
      HomePage(
        userName: widget.userName,
        pets: pets,
        favorites: widget.favorites,
        onToggleFavorite: widget.onToggleFavorite,
        onExplore: () => setState(() => _selectedIndex = 1),
      ),
      ExplorePage(
        pets: pets,
        favorites: widget.favorites,
        onToggleFavorite: widget.onToggleFavorite,
        onAddAnimal: widget.onAddAnimal,
      ),
      SavedPage(
        pets: pets,
        favorites: widget.favorites,
        onToggleFavorite: widget.onToggleFavorite,
      ),
      ProfilePage(
        userName: widget.userName,
        userEmail: widget.userEmail,
        listings: widget.listings,
        reports: widget.reports,
        onSignOut: widget.onSignOut,
        onAddAnimal: widget.onAddAnimal,
        onAddReport: widget.onAddReport,
        onReviewListing: widget.onReviewListing,
      ),
    ];
    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFFE3EEE5),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(icon: Icon(Icons.search), label: 'Explore'),
          NavigationDestination(
            icon: Icon(Icons.favorite_border),
            selectedIcon: Icon(Icons.favorite),
            label: 'Saved',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
