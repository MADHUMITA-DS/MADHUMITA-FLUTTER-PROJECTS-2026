import 'package:flutter/material.dart';
import '../models/item.dart';

class SearchProvider extends ChangeNotifier {
  String _query = '';
  ItemType? _filterType;
  ItemStatus? _filterStatus;
  String? _filterCategory;
  String? _filterCity;
  String _sortBy = 'newest';

  String get query => _query;
  ItemType? get filterType => _filterType;
  ItemStatus? get filterStatus => _filterStatus;
  String? get filterCategory => _filterCategory;
  String? get filterCity => _filterCity;
  String get sortBy => _sortBy;

  bool get hasActiveFilters =>
      _filterType != null ||
      _filterStatus != null ||
      _filterCategory != null ||
      _filterCity != null;

  void setQuery(String value) {
    _query = value;
    notifyListeners();
  }

  void setTypeFilter(ItemType? type) {
    _filterType = type;
    notifyListeners();
  }

  void setStatusFilter(ItemStatus? status) {
    _filterStatus = status;
    notifyListeners();
  }

  void setCategoryFilter(String? category) {
    _filterCategory = category;
    notifyListeners();
  }

  void setCityFilter(String? city) {
    _filterCity = city;
    notifyListeners();
  }

  void setSortBy(String sort) {
    _sortBy = sort;
    notifyListeners();
  }

  void clearFilters() {
    _filterType = null;
    _filterStatus = null;
    _filterCategory = null;
    _filterCity = null;
    _sortBy = 'newest';
    notifyListeners();
  }

  void clearSearch() {
    _query = '';
    clearFilters();
    notifyListeners();
  }
}
