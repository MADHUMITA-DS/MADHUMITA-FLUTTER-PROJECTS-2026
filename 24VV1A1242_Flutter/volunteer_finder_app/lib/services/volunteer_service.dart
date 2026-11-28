import '../models/availability.dart';
import '../models/volunteer_profile.dart';
import 'database_store.dart';

class VolunteerService {
  final DatabaseStore _store;

  VolunteerService(this._store);

  List<VolunteerProfile> getAll() {
    return _store.volunteerProfiles.values.toList()
      ..sort((a, b) => a.name.compareTo(b.name));
  }

  VolunteerProfile? get(String volunteerId) =>
      _store.volunteerProfiles[volunteerId];

  List<AvailabilityEntry> availabilityFor(String volunteerId) =>
      List.unmodifiable(_store.availability[volunteerId] ?? const []);

  bool hasAvailability(String volunteerId) {
    final entries = _store.availability[volunteerId] ?? const <AvailabilityEntry>[];
    return entries.any((e) => e.isValid);
  }

  double totalHours(String volunteerId) {
    final entries = _store.availability[volunteerId] ?? const <AvailabilityEntry>[];
    var total = 0.0;
    for (final e in entries) {
      if (e.isValid) total += e.hours;
    }
    return total;
  }

  Future<void> saveAvailability(
    String volunteerId,
    List<AvailabilityEntry> entries,
  ) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    _store.availability[volunteerId] = List.of(entries);
    _store.refresh();
  }

  Future<void> addAvailabilityEntry(AvailabilityEntry entry) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final current = List<AvailabilityEntry>.of(
      _store.availability[entry.volunteerId] ?? const [],
    );
    current
      ..removeWhere((e) => e.day == entry.day)
      ..add(entry);
    current.sort((a, b) {
      final order = _dayIndex(a.day).compareTo(_dayIndex(b.day));
      if (order != 0) return order;
      return a.startTime.hour.compareTo(b.startTime.hour);
    });
    _store.availability[entry.volunteerId] = current;
    _store.refresh();
  }

  Future<void> removeAvailabilityEntry(String volunteerId, String day) async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    final current = List<AvailabilityEntry>.of(
      _store.availability[volunteerId] ?? const [],
    )..removeWhere((e) => e.day == day);
    _store.availability[volunteerId] = current;
    _store.refresh();
  }

  List<VolunteerProfile> search({
    String query = '',
    String? skill,
    String? location,
    bool availableOnly = true,
  }) {
    var results = _store.volunteerProfiles.values.toList();
    final q = query.trim().toLowerCase();
    if (q.isNotEmpty) {
      results = results.where((v) {
        final nameMatch = v.name.toLowerCase().contains(q);
        final skillMatch =
            v.skills.any((s) => s.toLowerCase().contains(q));
        final locationMatch = v.location.toLowerCase().contains(q);
        return nameMatch || skillMatch || locationMatch;
      }).toList();
    }
    if (skill != null && skill.isNotEmpty) {
      final skillLower = skill.toLowerCase();
      results = results
          .where((v) => v.skills.any((s) => s.toLowerCase() == skillLower))
          .toList();
    }
    if (location != null && location.isNotEmpty) {
      final locLower = location.toLowerCase();
      results = results
          .where((v) => v.location.toLowerCase().contains(locLower))
          .toList();
    }
    if (availableOnly) {
      results = results.where((v) => hasAvailability(v.volunteerId)).toList();
    }
    results.sort((a, b) => a.name.compareTo(b.name));
    return results;
  }

  int _dayIndex(String day) {
    const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    final index = days.indexOf(day);
    return index < 0 ? 7 : index;
  }
}