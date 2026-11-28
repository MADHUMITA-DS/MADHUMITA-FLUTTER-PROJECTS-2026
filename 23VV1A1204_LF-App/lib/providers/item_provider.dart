import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../models/item.dart';
import '../data/mock_data.dart';

class ItemProvider extends ChangeNotifier {
  List<Item> _items = [];
  List<String> _savedItemIds = [];
  final Map<String, Uint8List> _imageBytes = {};

  List<Item> get items => _items;
  List<Item> get lostItems => _items.where((i) => i.type == ItemType.lost).toList();
  List<Item> get foundItems => _items.where((i) => i.type == ItemType.found).toList();
  List<Item> get activeLostItems => _items.where((i) => i.type == ItemType.lost && i.status != ItemStatus.recovered).toList();
  List<Item> get activeFoundItems => _items.where((i) => i.type == ItemType.found && i.status != ItemStatus.recovered).toList();
  List<Item> get savedItems => _items.where((i) => _savedItemIds.contains(i.id)).toList();
  List<String> get savedItemIds => _savedItemIds;

  List<Item> getMyPosts(String userId) {
    return _items.where((i) => i.postedById == userId).toList();
  }

  List<Item> getMyLostPosts(String userId) {
    return _items.where((i) => i.postedById == userId && i.type == ItemType.lost).toList();
  }

  List<Item> getMyFoundPosts(String userId) {
    return _items.where((i) => i.postedById == userId && i.type == ItemType.found).toList();
  }

  List<Item> getMyRecoveredPosts(String userId) {
    return _items.where((i) => i.postedById == userId && i.status == ItemStatus.recovered).toList();
  }

  void init() {
    _items = [...MockData.lostItems, ...MockData.foundItems];
    _items.sort((a, b) => b.postedAt.compareTo(a.postedAt));
    notifyListeners();
  }

  void setSavedItemIds(List<String> ids) {
    _savedItemIds = ids;
    notifyListeners();
  }

  bool isSaved(String itemId) => _savedItemIds.contains(itemId);

  void toggleSave(String itemId) {
    if (_savedItemIds.contains(itemId)) {
      _savedItemIds.remove(itemId);
    } else {
      _savedItemIds.add(itemId);
    }
    notifyListeners();
  }

  void addItem(Item item) {
    _items.insert(0, item);
    notifyListeners();
  }

  void addItemImage(String path, Uint8List bytes) {
    _imageBytes[path] = bytes;
  }

  Uint8List? getImageBytes(String? path) {
    if (path == null) return null;
    return _imageBytes[path];
  }

  void updateItem(Item item) {
    final index = _items.indexWhere((i) => i.id == item.id);
    if (index != -1) {
      _items[index] = item;
      notifyListeners();
    }
  }

  void deleteItem(String itemId) {
    _items.removeWhere((i) => i.id == itemId);
    _savedItemIds.remove(itemId);
    notifyListeners();
  }

  void markAsRecovered(String itemId) {
    final index = _items.indexWhere((i) => i.id == itemId);
    if (index != -1) {
      _items[index] = _items[index].copyWith(status: ItemStatus.recovered);
      notifyListeners();
    }
  }

  Item? getItemById(String id) {
    try {
      return _items.firstWhere((i) => i.id == id);
    } catch (_) {
      return null;
    }
  }

  List<Item> searchItems(String query) {
    if (query.isEmpty) return _items;
    final q = query.toLowerCase();
    return _items.where((item) {
      return item.title.toLowerCase().contains(q) ||
          item.description.toLowerCase().contains(q) ||
          item.category.toLowerCase().contains(q) ||
          item.location.toLowerCase().contains(q) ||
          item.city.toLowerCase().contains(q) ||
          (item.brand?.toLowerCase().contains(q) ?? false);
    }).toList();
  }

  List<Item> filterItems({
    ItemType? type,
    ItemStatus? status,
    String? category,
    String? city,
    DateTime? startDate,
    DateTime? endDate,
    String? sortBy,
  }) {
    var filtered = List<Item>.from(_items);

    if (type != null) {
      filtered = filtered.where((i) => i.type == type).toList();
    }
    if (status != null) {
      filtered = filtered.where((i) => i.status == status).toList();
    }
    if (category != null && category.isNotEmpty) {
      filtered = filtered.where((i) => i.category == category).toList();
    }
    if (city != null && city.isNotEmpty) {
      filtered = filtered.where((i) => i.city.toLowerCase() == city.toLowerCase()).toList();
    }
    if (startDate != null) {
      filtered = filtered.where((i) => i.date.isAfter(startDate)).toList();
    }
    if (endDate != null) {
      filtered = filtered.where((i) => i.date.isBefore(endDate)).toList();
    }

    if (sortBy == 'oldest') {
      filtered.sort((a, b) => a.postedAt.compareTo(b.postedAt));
    } else {
      filtered.sort((a, b) => b.postedAt.compareTo(a.postedAt));
    }

    return filtered;
  }

  List<Item> getNearbyItems(double lat, double lng, double radiusKm) {
    return _items.where((item) {
      if (item.latitude == null || item.longitude == null) return false;
      final distance = _calculateDistance(lat, lng, item.latitude!, item.longitude!);
      return distance <= radiusKm;
    }).toList();
  }

  double _calculateDistance(double lat1, double lng1, double lat2, double lng2) {
    final dLat = (lat2 - lat1) * 111.0;
    final dLng = (lng2 - lng1) * 111.0 * cos(lat1 * pi / 180);
    return sqrt(dLat * dLat + dLng * dLng);
  }
}
