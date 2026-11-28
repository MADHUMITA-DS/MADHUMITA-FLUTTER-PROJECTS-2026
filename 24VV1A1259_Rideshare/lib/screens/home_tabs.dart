import 'package:flutter/material.dart';

import '../database/database_helper.dart';
import 'chat_screen.dart';
import '../models/booking.dart';
import '../models/location_selection.dart';
import '../models/ride.dart';
import '../models/user.dart';
import '../services/authentication.dart';
import '../services/session_controller.dart';
import '../theme/app_colors.dart';
import '../widgets/location_picker.dart';
import '../widgets/ride_card.dart';
import '../widgets/route_visual.dart';
import 'my_bookings_screen.dart';
import 'login_screen.dart';
import 'post_ride_screen.dart';
import 'profile_settings_screen.dart';
import 'ride_details_screen.dart';

export 'chat_screen.dart' show ChatListPage;

// -----------------------------------------------------------------------
// HOME SCREEN — bottom navigation shell
// -----------------------------------------------------------------------
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  final _findRidesPageKey = GlobalKey<_FindRidesPageState>();
  final _myRidesPageKey = GlobalKey<_MyRidesPageState>();
  final _profilePageKey = GlobalKey<_ProfilePageState>();

  late final List<Widget> _pages = [
    FindRidesPage(key: _findRidesPageKey),
    MyRidesPage(key: _myRidesPageKey),
    const ChatListPage(),
    ProfilePage(
      key: _profilePageKey,
      onOpenBookings: _openMyBookings,
      onLogout: _returnToFindRides,
    ),
  ];

  void _returnToFindRides() {
    if (mounted) setState(() => _currentIndex = 0);
  }

  Future<void> _openPostRide() async {
    if (!await requireAuthentication(context) || !mounted) return;
    final didSave = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => const PostRideScreen()));
    if (didSave == true) {
      await _findRidesPageKey.currentState?.loadRides();
      await _myRidesPageKey.currentState?.loadRides();
      await _profilePageKey.currentState?.loadProfileStats();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Ride saved successfully.')));
    }
  }

  Future<void> _openMyBookings() async {
    if (!await requireAuthentication(context) || !mounted) return;
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const MyBookingsScreen()));
    if (mounted) {
      await _findRidesPageKey.currentState?.loadRides();
      await _myRidesPageKey.currentState?.loadRides();
      await _profilePageKey.currentState?.loadProfileStats();
    }
  }

  Future<void> _selectTab(int index) async {
    if ((index == 1 || index == 3) && !await requireAuthentication(context)) {
      return;
    }
    if (index == 0) {
      await _findRidesPageKey.currentState?.loadRides();
    } else if (index == 1) {
      await _myRidesPageKey.currentState?.loadRides();
    } else if (index == 3) {
      await _profilePageKey.currentState?.loadProfileStats();
    }
    if (!mounted) return;
    if (mounted) setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(child: _pages[_currentIndex]),
      floatingActionButton: _currentIndex == 0
          ? FloatingActionButton(
              onPressed: _openPostRide,
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              child: const Icon(Icons.add_rounded),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: _selectTab,
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.sky,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.search_rounded),
            selectedIcon: Icon(Icons.search_rounded),
            label: 'Find',
          ),
          NavigationDestination(
            icon: Icon(Icons.directions_car_outlined),
            selectedIcon: Icon(Icons.directions_car_rounded),
            label: 'My Rides',
          ),
          NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline_rounded),
            selectedIcon: Icon(Icons.chat_rounded),
            label: 'Chat',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------
// FIND RIDES PAGE (Home tab)
// -----------------------------------------------------------------------
class FindRidesPage extends StatefulWidget {
  const FindRidesPage({super.key});

  @override
  State<FindRidesPage> createState() => _FindRidesPageState();
}

class _RideFilter {
  final double? maximumPrice;
  final double? minimumRating;
  final int? minimumSeats;

  const _RideFilter({this.maximumPrice, this.minimumRating, this.minimumSeats});
}

class _FindRidesPageState extends State<FindRidesPage> {
  List<Ride> _rides = [];
  List<Ride> _visibleRides = [];
  RideSearchLocations _searchLocations = const RideSearchLocations();
  double? _maximumPrice;
  double? _minimumRating;
  int? _minimumSeats;
  bool _isLoading = true;
  Object? _error;

  @override
  void initState() {
    super.initState();
    loadRides();
  }

  Future<void> loadRides() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final rides = await DatabaseHelper.instance.getAllRides();
      final searchLocations = await DatabaseHelper.instance
          .getRideSearchLocations();
      if (!mounted) return;
      setState(() {
        _rides = rides;
        _visibleRides = rides;
        _searchLocations = searchLocations;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _isLoading = false;
      });
    }
  }

  Future<void> _runSearch() async {
    final pickup = _searchLocations.pickup;
    final dropoff = _searchLocations.dropoff;
    if (pickup == null && dropoff == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select a pickup or drop-off location.')),
      );
      return;
    }
    await _searchRides(pickup, dropoff);
  }

  Future<void> _searchRides(
    LocationSelection? pickup,
    LocationSelection? dropoff,
  ) async {
    setState(() {
      _isLoading = true;
      _error = null;
      _searchLocations = RideSearchLocations(pickup: pickup, dropoff: dropoff);
    });
    try {
      final rides = await DatabaseHelper.instance.findRides(
        fromLocation: pickup?.address,
        toLocation: dropoff?.address,
        fromLatitude: pickup?.latitude,
        fromLongitude: pickup?.longitude,
        toLatitude: dropoff?.latitude,
        toLongitude: dropoff?.longitude,
      );
      if (!mounted) return;
      setState(() {
        _visibleRides = _maximumPrice == null
            ? rides
            : rides.where((ride) => ride.price <= _maximumPrice!).toList();
        if (_minimumRating != null) {
          _visibleRides = _visibleRides
              .where((ride) => ride.rating >= _minimumRating!)
              .toList();
        }
        if (_minimumSeats != null) {
          _visibleRides = _visibleRides
              .where((ride) => ride.seatsAvailable >= _minimumSeats!)
              .toList();
        }
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _isLoading = false;
      });
    }
  }

  Future<void> _selectPickup(LocationSelection? selection) async {
    if (selection == null) return;
    final updated = _searchLocations.confirmPickup(selection);
    await _saveSearchLocations(updated);
  }

  Future<void> _selectDropoff(LocationSelection? selection) async {
    if (selection == null) return;
    final updated = _searchLocations.confirmDropoff(selection);
    await _saveSearchLocations(updated);
  }

  Future<void> _saveSearchLocations(RideSearchLocations locations) async {
    try {
      await DatabaseHelper.instance.saveRideSearchLocations(locations);
      if (mounted) setState(() => _searchLocations = locations);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to save selected locations: $error')),
      );
    }
  }

  Future<void> _clearSearch() async {
    const cleared = RideSearchLocations();
    try {
      await DatabaseHelper.instance.saveRideSearchLocations(cleared);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to clear selected locations: $error')),
      );
      return;
    }
    setState(() {
      _searchLocations = cleared;
      _maximumPrice = null;
      _minimumRating = null;
      _minimumSeats = null;
      _visibleRides = _rides;
    });
  }

  Future<void> _showFilters() async {
    final selectedFilters = await showModalBottomSheet<_RideFilter>(
      context: context,
      builder: (sheetContext) {
        var maximumPrice = _maximumPrice ?? 0;
        var minimumRating = _minimumRating ?? 0;
        var minimumSeats = _minimumSeats ?? 0;
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Filter rides',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    DropdownButtonFormField<double>(
                      initialValue: maximumPrice,
                      decoration: const InputDecoration(
                        labelText: 'Maximum price',
                      ),
                      items: const [0, 40, 50, 60]
                          .map(
                            (value) => DropdownMenuItem(
                              value: value.toDouble(),
                              child: Text(
                                value == 0 ? 'Any price' : 'Up to ₹$value',
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (value) =>
                          setSheetState(() => maximumPrice = value ?? 0),
                    ),
                    DropdownButtonFormField<double>(
                      initialValue: minimumRating,
                      decoration: const InputDecoration(
                        labelText: 'Minimum rating',
                      ),
                      items: const [0, 4, 4.5, 5]
                          .map(
                            (value) => DropdownMenuItem(
                              value: value.toDouble(),
                              child: Text(
                                value == 0
                                    ? 'Any rating'
                                    : '$value stars or higher',
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (value) =>
                          setSheetState(() => minimumRating = value ?? 0),
                    ),
                    DropdownButtonFormField<int>(
                      initialValue: minimumSeats,
                      decoration: const InputDecoration(
                        labelText: 'Minimum available seats',
                      ),
                      items: const [0, 1, 2, 3]
                          .map(
                            (value) => DropdownMenuItem(
                              value: value,
                              child: Text(
                                value == 0
                                    ? 'Any seats'
                                    : '$value seats or more',
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (value) =>
                          setSheetState(() => minimumSeats = value ?? 0),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.of(
                              sheetContext,
                            ).pop(const _RideFilter()),
                            child: const Text('Clear'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () => Navigator.of(sheetContext).pop(
                              _RideFilter(
                                maximumPrice: maximumPrice == 0
                                    ? null
                                    : maximumPrice,
                                minimumRating: minimumRating == 0
                                    ? null
                                    : minimumRating,
                                minimumSeats: minimumSeats == 0
                                    ? null
                                    : minimumSeats,
                              ),
                            ),
                            child: const Text('Apply'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
    if (!mounted || selectedFilters == null) return;
    _maximumPrice = selectedFilters.maximumPrice;
    _minimumRating = selectedFilters.minimumRating;
    _minimumSeats = selectedFilters.minimumSeats;
    await _searchRides(_searchLocations.pickup, _searchLocations.dropoff);
  }

  @override
  Widget build(BuildContext context) {
    final horizontalPadding = MediaQuery.sizeOf(context).width >= 720
        ? 32.0
        : 20.0;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820),
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  20,
                  horizontalPadding,
                  8,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Good morning',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Where are you headed?',
                      style: TextStyle(
                        fontSize: 30,
                        height: 1.05,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 20),
                    const _TravelBanner(),
                    const SizedBox(height: 18),
                    _RouteSearchCard(
                      selectedFrom: _searchLocations.pickup,
                      selectedTo: _searchLocations.dropoff,
                      onPickupSelected: _selectPickup,
                      onDropoffSelected: _selectDropoff,
                      onSearch: _runSearch,
                    ),
                    const SizedBox(height: 28),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Text(
                            'Available rides near you',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          onPressed: _isLoading ? null : _showFilters,
                          icon: const Icon(Icons.tune_rounded, size: 18),
                          label: Text(
                            _minimumRating != null ||
                                    _minimumSeats != null ||
                                    _maximumPrice != null
                                ? 'Filters on'
                                : 'Filter',
                            maxLines: 1,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                  ],
                ),
              ),
            ),
            if (_isLoading)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _MessageState(
                  message: 'Unable to load rides.',
                  actionLabel: 'Try again',
                  onAction: loadRides,
                ),
              )
            else if (_visibleRides.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _MessageState(
                  message: 'No rides found.',
                  actionLabel: 'Clear search',
                  onAction: _clearSearch,
                ),
              )
            else
              SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate((context, index) {
                    final ride = _visibleRides[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: RideCard(
                        ride: ride,
                        onTap: () async {
                          final didChange = await Navigator.of(context)
                              .push<bool>(
                                MaterialPageRoute(
                                  builder: (_) => RideDetailsScreen(ride: ride),
                                ),
                              );
                          if (didChange == true) await loadRides();
                        },
                      ),
                    );
                  }, childCount: _visibleRides.length),
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 20)),
          ],
        ),
      ),
    );
  }
}

class _MessageState extends StatelessWidget {
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _MessageState({required this.message, this.actionLabel, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.94, end: 1),
        duration: MediaQuery.of(context).disableAnimations
            ? Duration.zero
            : const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        builder: (context, scale, child) => Opacity(
          opacity: scale.clamp(0, 1),
          child: Transform.scale(scale: scale, child: child),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: const BoxDecoration(
                color: AppColors.sky,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.alt_route_rounded,
                size: 32,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (actionLabel != null) ...[
              const SizedBox(height: 12),
              TextButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

class _RouteSearchCard extends StatelessWidget {
  final LocationSelection? selectedFrom;
  final LocationSelection? selectedTo;
  final ValueChanged<LocationSelection?> onPickupSelected;
  final ValueChanged<LocationSelection?> onDropoffSelected;
  final Future<void> Function() onSearch;

  const _RouteSearchCard({
    required this.selectedFrom,
    required this.selectedTo,
    required this.onPickupSelected,
    required this.onDropoffSelected,
    required this.onSearch,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _SearchLocationButton(
              icon: Icons.trip_origin,
              label: 'Confirm pickup',
              value: selectedFrom,
              onSelected: onPickupSelected,
            ),
            const Padding(
              padding: EdgeInsets.only(left: 10),
              child: Row(
                children: [
                  SizedBox(
                    width: 20,
                    height: 16,
                    child: Center(
                      child: SizedBox(
                        width: 1.5,
                        height: 16,
                        child: ColoredBox(color: AppColors.divider),
                      ),
                    ),
                  ),
                  Expanded(child: Divider(height: 1, color: AppColors.divider)),
                ],
              ),
            ),
            _SearchLocationButton(
              icon: Icons.location_on_rounded,
              label: 'Confirm drop-off',
              value: selectedTo,
              onSelected: onDropoffSelected,
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: onSearch,
                icon: const Icon(Icons.search_rounded, size: 20),
                label: const Text('Search Rides'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchLocationButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final LocationSelection? value;
  final ValueChanged<LocationSelection?> onSelected;

  const _SearchLocationButton({
    required this.icon,
    required this.label,
    required this.value,
    required this.onSelected,
  });

  Future<void> _chooseLocation(BuildContext context) async {
    final selected = await LocationPicker.pick(
      context,
      actionLabel: label,
      initialSelection: value,
    );
    if (context.mounted && selected != null) onSelected(selected);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$label: ${value?.address ?? 'Select location'}',
      child: InkWell(
        onTap: () => _chooseLocation(context),
        borderRadius: BorderRadius.circular(10),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeInOut,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: value == null ? Colors.transparent : AppColors.sky,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 20,
                color: value == null
                    ? AppColors.textMuted
                    : icon == Icons.location_on_rounded
                    ? AppColors.accent
                    : AppColors.primary,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                    Text(
                      value?.address ?? 'Select location',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: value == null
                            ? AppColors.textMuted
                            : AppColors.textDark,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.expand_more_rounded, color: AppColors.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}

class _TravelBanner extends StatelessWidget {
  const _TravelBanner();

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 14, 10, 14),
      decoration: BoxDecoration(
        color: AppColors.primaryDark,
        borderRadius: BorderRadius.circular(AppRadii.banner),
      ),
      child: Row(
        children: [
          const Expanded(
            flex: 6,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Good rides.\nGreat company.',
                  style: TextStyle(
                    color: Colors.white,
                    height: 1.12,
                    fontWeight: FontWeight.w800,
                    fontSize: 19,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Make the journey yours.',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Color(0xFFDCEBFF), fontSize: 11.5),
                ),
              ],
            ),
          ),
          SizedBox(width: width < 400 ? 112 : 148),
          Expanded(
            flex: 5,
            child: RouteVisual(
              height: 96,
              background: AppColors.sky,
              pathColor: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------
// RIDE CARD (reusable)
// -----------------------------------------------------------------------
DateTime _rideDateTime(Ride ride) {
  final now = DateTime.now();
  final normalizedDate = ride.date.trim().toLowerCase();
  DateTime date;
  if (normalizedDate == 'today') {
    date = DateTime(now.year, now.month, now.day);
  } else if (normalizedDate == 'tomorrow') {
    date = DateTime(now.year, now.month, now.day + 1);
  } else {
    date = DateTime.tryParse(ride.date) ?? now;
  }

  final timeMatch = RegExp(
    r'^(\d{1,2}):(\d{2})\s*(AM|PM)$',
    caseSensitive: false,
  ).firstMatch(ride.time.trim());
  if (timeMatch == null) return date;
  var hour = int.parse(timeMatch.group(1)!);
  final minute = int.parse(timeMatch.group(2)!);
  final period = timeMatch.group(3)!.toUpperCase();
  if (period == 'PM' && hour != 12) hour += 12;
  if (period == 'AM' && hour == 12) hour = 0;
  return DateTime(date.year, date.month, date.day, hour, minute);
}

// -----------------------------------------------------------------------
// MY RIDES PAGE
// -----------------------------------------------------------------------
class MyRidesPage extends StatefulWidget {
  const MyRidesPage({super.key});

  @override
  State<MyRidesPage> createState() => _MyRidesPageState();
}

class _MyRidesPageState extends State<MyRidesPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController = TabController(
    length: 2,
    vsync: this,
  );
  List<Ride> _postedRides = [];
  List<Booking> _bookings = [];
  bool _isLoading = true;
  Object? _error;

  @override
  void initState() {
    super.initState();
    loadRides();
  }

  Future<void> loadRides() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }
    try {
      final rides = await DatabaseHelper.instance.getPostedRides();
      final bookings = await DatabaseHelper.instance
          .getBookingsForCurrentUser();
      if (!mounted) return;
      setState(() {
        _postedRides = rides;
        _bookings = bookings;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'My Rides',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppColors.textDark,
              ),
            ),
          ),
        ),
        TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textMuted,
          indicatorColor: AppColors.primary,
          tabs: const [
            Tab(text: 'Upcoming'),
            Tab(text: 'Past'),
          ],
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildRidesTab(
                _postedRides.where((ride) => !_isPastRide(ride)).toList(),
                _bookings.where((booking) => !_isPastBooking(booking)).toList(),
                upcoming: true,
              ),
              _buildRidesTab(
                _postedRides.where(_isPastRide).toList(),
                _bookings.where(_isPastBooking).toList(),
                upcoming: false,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRidesTab(
    List<Ride> rides,
    List<Booking> bookings, {
    required bool upcoming,
  }) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return _MessageState(
        message: 'Unable to load rides.',
        actionLabel: 'Try again',
        onAction: loadRides,
      );
    }
    if (rides.isEmpty && bookings.isEmpty) {
      return _MessageState(
        message: upcoming ? 'No upcoming rides.' : 'No past rides.',
        actionLabel: upcoming ? 'Post a ride' : null,
        onAction: upcoming ? _openPostRide : null,
      );
    }
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        if (rides.isNotEmpty) ...[
          _sectionTitle('My Posted Rides', AppColors.primary),
          ...rides.map((ride) => _rideListItem(ride, upcoming)),
        ],
        if (bookings.isNotEmpty) ...[
          if (rides.isNotEmpty) const SizedBox(height: 18),
          _sectionTitle('My Booked Rides', AppColors.ink),
          ...bookings.map(_bookingListItem),
        ],
      ],
    );
  }

  Widget _sectionTitle(String text, Color color) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      children: [
        Container(
          width: 4,
          height: 20,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          text,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
      ],
    ),
  );

  Widget _rideListItem(Ride ride, bool upcoming) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Opacity(
      opacity: upcoming ? 1 : 0.65,
      child: RideCard(
        ride: ride,
        onTap: () async {
          final didChange = await Navigator.of(context).push<bool>(
            MaterialPageRoute(builder: (_) => RideDetailsScreen(ride: ride)),
          );
          if (didChange == true) await loadRides();
        },
      ),
    ),
  );

  Widget _bookingListItem(Booking booking) => Card(
    margin: const EdgeInsets.only(bottom: 14),
    child: ListTile(
      tileColor: AppColors.sky.withValues(alpha: 0.5),
      contentPadding: const EdgeInsets.all(14),
      title: Text(
        booking.driverName,
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      subtitle: Text(
        '${booking.fromLocation} → ${booking.toLocation}\n'
        '${booking.date} · ${booking.time}\n'
        '${booking.seatsBooked} seat(s) · ₹${booking.totalPrice.toStringAsFixed(0)}',
      ),
      trailing: Text(
        booking.status,
        style: const TextStyle(color: AppColors.primary),
      ),
      onTap: () async {
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => BookingDetailsScreen(booking: booking),
          ),
        );
        if (mounted) await loadRides();
      },
    ),
  );

  bool _isPastBooking(Booking booking) {
    if (booking.isCancelled) return true;
    final now = DateTime.now();
    final normalizedDate = booking.date.trim().toLowerCase();
    DateTime? date;
    if (normalizedDate == 'today') {
      date = DateTime(now.year, now.month, now.day);
    } else if (normalizedDate == 'tomorrow') {
      date = DateTime(now.year, now.month, now.day + 1);
    } else {
      date = DateTime.tryParse(booking.date);
    }
    if (date == null) return false;
    final timeMatch = RegExp(
      r'^(\d{1,2}):(\d{2})\s*(AM|PM)$',
      caseSensitive: false,
    ).firstMatch(booking.time.trim());
    if (timeMatch == null) return date.isBefore(now);
    var hour = int.parse(timeMatch.group(1)!);
    final minute = int.parse(timeMatch.group(2)!);
    final period = timeMatch.group(3)!.toUpperCase();
    if (period == 'PM' && hour != 12) hour += 12;
    if (period == 'AM' && hour == 12) hour = 0;
    return DateTime(
      date.year,
      date.month,
      date.day,
      hour,
      minute,
    ).isBefore(now);
  }

  bool _isPastRide(Ride ride) => _rideDateTime(ride).isBefore(DateTime.now());

  Future<void> _openPostRide() async {
    final didSave = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => const PostRideScreen()));
    if (didSave == true) await loadRides();
  }
}

// -----------------------------------------------------------------------
// PROFILE PAGE
// -----------------------------------------------------------------------
class ProfilePage extends StatefulWidget {
  final VoidCallback? onOpenBookings;
  final VoidCallback? onLogout;

  const ProfilePage({super.key, this.onOpenBookings, this.onLogout});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  LocalUser? _user;
  int _ridesPosted = 0;
  int _ridesTaken = 0;
  bool _isLoading = true;
  Object? _error;

  @override
  void initState() {
    super.initState();
    loadProfileStats();
  }

  Future<void> loadProfileStats() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final ridesPosted = await DatabaseHelper.instance.getPostedRideCount();
      final bookings = await DatabaseHelper.instance
          .getBookingsForCurrentUser();
      final user = await DatabaseHelper.instance.getCurrentUser();
      if (!mounted) return;
      setState(() {
        _ridesPosted = ridesPosted;
        _ridesTaken = bookings.where((booking) => !booking.isCancelled).length;
        _user = user;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _isLoading = false;
      });
    }
  }

  Future<void> _openProfileEditor() async {
    final user = _user;
    if (user == null) return;
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => EditProfileScreen(user: user)),
    );
    if (changed == true) await loadProfileStats();
  }

  Future<void> _openSettings(Widget screen) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
    if (mounted) await loadProfileStats();
  }

  Future<void> _logout() async {
    try {
      await DatabaseHelper.instance.clearSession();
      SessionController.instance.signOut();
      widget.onLogout?.call();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Unable to log out: $error')));
    }
  }

  Future<void> _switchDemoAccount() async {
    try {
      await DatabaseHelper.instance.clearSession();
      SessionController.instance.signOut();
      widget.onLogout?.call();
      if (!mounted) return;
      await Navigator.of(context, rootNavigator: true).pushAndRemoveUntil<void>(
        MaterialPageRoute(builder: (_) => const LoginScreen(fromWelcome: true)),
        (_) => false,
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to switch demo account: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: const BoxDecoration(
            color: AppColors.ink,
            borderRadius: BorderRadius.all(Radius.circular(22)),
          ),
          child: Row(
            children: [
              const CircleAvatar(
                radius: 34,
                backgroundColor: AppColors.primary,
                child: Text(
                  'YOU',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _user?.name ?? 'Loading profile...',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _user?.email ?? '',
                      style: const TextStyle(
                        fontSize: 13,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        if (_isLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_error != null)
          _MessageState(
            message: 'Unable to load profile data.',
            actionLabel: 'Try again',
            onAction: loadProfileStats,
          )
        else
          Container(
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.divider),
            ),
            child: Row(
              children: [
                _statItem('$_ridesPosted', 'Rides Posted'),
                _vDivider(),
                _statItem('$_ridesTaken', 'Rides Taken'),
                _vDivider(),
                _statItem('Not rated', 'Rating'),
              ],
            ),
          ),
        const SizedBox(height: 24),
        _menuTile(
          context,
          Icons.person_outline_rounded,
          'Edit Profile',
          onTap: _openProfileEditor,
        ),
        _menuTile(
          context,
          Icons.bookmark_outline_rounded,
          'My Bookings',
          onTap: widget.onOpenBookings,
        ),
        _menuTile(
          context,
          Icons.directions_car_outlined,
          'My Vehicle',
          onTap: () => _openSettings(const VehicleScreen()),
        ),
        _menuTile(
          context,
          Icons.payment_rounded,
          'Payment Methods',
          onTap: () => _openSettings(const PaymentMethodsScreen()),
        ),
        _menuTile(
          context,
          Icons.notifications_none_rounded,
          'Notifications',
          onTap: () => _openSettings(const NotificationPreferencesScreen()),
        ),
        _menuTile(
          context,
          Icons.help_outline_rounded,
          'Help & Support',
          onTap: () => _openSettings(const HelpSupportScreen()),
        ),
        _menuTile(
          context,
          Icons.switch_account_rounded,
          'Switch demo account',
          onTap: _switchDemoAccount,
        ),
        _menuTile(
          context,
          Icons.logout_rounded,
          'Log Out',
          isDestructive: true,
          onTap: _logout,
        ),
      ],
    );
  }

  Widget _statItem(String value, String label) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: value.length > 8 ? 12 : 17,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }

  Widget _vDivider() =>
      Container(width: 1, height: 34, color: AppColors.divider);

  Widget _menuTile(
    BuildContext context,
    IconData icon,
    String label, {
    bool isDestructive = false,
    VoidCallback? onTap,
  }) {
    final color = isDestructive ? AppColors.error : AppColors.textDark;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(
          icon,
          color: isDestructive ? AppColors.error : AppColors.primary,
        ),
        title: Text(
          label,
          style: TextStyle(color: color, fontWeight: FontWeight.w500),
        ),
        trailing: const Icon(
          Icons.chevron_right_rounded,
          color: AppColors.textMuted,
        ),
        onTap:
            onTap ??
            () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    '$label is not configured in this local version.',
                  ),
                ),
              );
            },
      ),
    );
  }
}
