import 'package:flutter/foundation.dart';
import '../models/parking_location.dart';
import '../services/parking_service.dart';

class ParkingProvider extends ChangeNotifier {
  final ParkingService _parkingService;
  bool _showOpenOnly = true;
  String _sortBy = 'nearest';
  String _query = '';

  ParkingProvider({ParkingService? parkingService})
      : _parkingService = parkingService ?? ParkingService();

  List<ParkingLocation> get allLocations => _parkingService.all;

  List<ParkingLocation> get locations {
    final result = _applyFilters();
    return result;
  }

  List<ParkingLocation> get nearbyLocations => _parkingService.nearby;

  bool get showOpenOnly => _showOpenOnly;
  String get sortBy => _sortBy;
  bool get isLoading => false;

  ParkingLocation getById(String id) => _parkingService.getById(id);

  int get totalAvailableSlots => _parkingService.all
      .fold(0, (sum, l) => sum + l.availableSlots);

  int get totalParkingSpots =>
      _parkingService.all.fold(0, (sum, l) => sum + l.totalSlots);

  int get totalOccupiedSlots =>
      _parkingService.all.fold(0, (sum, l) => sum + l.occupiedSlots);

  void setQuery(String query) {
    _query = query;
    notifyListeners();
  }

  void toggleOpenOnly() {
    _showOpenOnly = !_showOpenOnly;
    notifyListeners();
  }

  void setSortBy(String sortBy) {
    _sortBy = sortBy;
    notifyListeners();
  }

  List<ParkingLocation> _applyFilters() {
    List<ParkingLocation> result;

    if (_query.isNotEmpty) {
      result = _parkingService.search(_query);
    } else {
      result = _parkingService.all;
    }

    if (_showOpenOnly) {
      result = result.where((l) => l.isOpen).toList();
    }

    switch (_sortBy) {
      case 'cheapest':
        result.sort((a, b) => a.pricePerHour.compareTo(b.pricePerHour));
        break;
      case 'highestRated':
        result.sort((a, b) => b.rating.compareTo(a.rating));
        break;
      case 'mostAvailable':
        result.sort((a, b) => b.availableSlots.compareTo(a.availableSlots));
        break;
      case 'nearest':
      default:
        result.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
    }

    return result;
  }
}