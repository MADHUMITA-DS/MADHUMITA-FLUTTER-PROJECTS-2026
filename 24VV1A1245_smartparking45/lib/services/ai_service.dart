import '../models/parking_location.dart';
import '../services/parking_service.dart';
import '../utils/formatters.dart';

/// Interface for the AI engine so a real provider (API/LLM) can replace the
/// local rule-based engine later without touching the UI.
abstract class AiEngine {
  Future<String> getRecommendation();
  Future<String> respondToMessage(String message);
}

/// Rule-based local engine. Analyzes mock parking data and explains the
/// reasoning behind every recommendation.
class LocalAiEngine implements AiEngine {
  final ParkingService _parkingService;

  LocalAiEngine({ParkingService? parkingService})
      : _parkingService = parkingService ?? ParkingService();

  @override
  Future<String> getRecommendation() async {
    await _think();
    return _explainRecommendation(_bestMatch());
  }

  @override
  Future<String> respondToMessage(String message) async {
    await _think();
    final m = message.toLowerCase();

    if (m.contains('cheapest') || m.contains('cheap')) {
      return _cheapestAnswer();
    }
    if (m.contains('closest') || m.contains('nearest') || m.contains('close')) {
      return _closestAnswer();
    }
    if (m.contains('available') && m.contains('most')) {
      return _mostAvailableAnswer();
    }
    if (m.contains('cost') ||
        m.contains('price') ||
        m.contains('how much') ||
        m.contains('fee')) {
      return _priceAnswer();
    }
    if (m.contains('facilit')) {
      return _facilitiesAnswer();
    }
    if (m.contains('show')) {
      return _availableAnswer();
    }
    if (m.contains('recommend') ||
        m.contains('best') ||
        m.contains('where should') ||
        m.contains('park for me') ||
        m.contains('find') ||
        m.contains('suggest')) {
      return _explainRecommendation(_bestMatch());
    }
    return _defaultAnswer();
  }

  ParkingLocation _bestMatch() {
    final locations = _parkingService.all
        .where((l) => l.isOpen && l.availableSlots > 0)
        .toList();

    double minDistance = locations
        .map((l) => l.distanceKm)
        .reduce((a, b) => a < b ? a : b);
    double minPrice = locations
        .map((l) => l.pricePerHour)
        .reduce((a, b) => a < b ? a : b);

    ParkingLocation best = locations.first;
    double bestScore = double.negativeInfinity;

    for (final l in locations) {
      final distanceScore = minDistance / l.distanceKm;
      final priceScore = minPrice / l.pricePerHour;
      final ratingScore = l.rating / 5.0;
      final availabilityScore =
          (l.availableSlots / l.totalSlots).clamp(0.0, 1.0);

      // User-friendly weighting: availability and distance matter most.
      final score = distanceScore * 0.30 +
          availabilityScore * 0.30 +
          priceScore * 0.20 +
          ratingScore * 0.20;

      if (score > bestScore) {
        bestScore = score;
        best = l;
      }
    }
    return best;
  }

  String _explainRecommendation(ParkingLocation best) {
    final reasons = <String>[];

    if (best.availableSlots >= 30) {
      reasons.add('has plenty of space with ${best.availableSlots} available slots');
    } else {
      reasons.add('currently has ${best.availableSlots} available slots');
    }

    if (best.distanceKm <= 1.0) {
      reasons.add('is just ${Formatters.distance(best.distanceKm)} away');
    } else {
      reasons.add('is ${Formatters.distance(best.distanceKm)} away');
    }

    if (best.rating >= 4.5) {
      reasons.add('has an excellent ${best.rating.toStringAsFixed(1)}★ rating');
    } else if (best.rating >= 4.0) {
      reasons.add('has a good ${best.rating.toStringAsFixed(1)}★ rating');
    }

    reasons.add('costs ${Formatters.currency(best.pricePerHour)} per hour');

    return '${best.name} is recommended for you because it ${reasons.join(', ')}. '
        'It offers the best overall balance of distance, availability, price and quality.';
  }

  String _cheapestAnswer() {
    final loc = _parkingService.cheapest.first;
    return 'The most budget-friendly option is ${loc.name} at '
        '${Formatters.currency(loc.pricePerHour)}/hour. It is '
        '${Formatters.distance(loc.distanceKm)} away and currently has '
        '${loc.availableSlots} slots open.';
  }

  String _closestAnswer() {
    final loc = _parkingService.nearby.first;
    return 'The closest option is ${loc.name}, only ${Formatters.distance(loc.distanceKm)} away. '
        'It charges ${Formatters.currency(loc.pricePerHour)}/hour and has '
        '${loc.availableSlots} slots available.';
  }

  String _mostAvailableAnswer() {
    final loc = _parkingService.mostAvailable.first;
    return '${loc.name} has the most empty slots right now: '
        '${loc.availableSlots} of ${loc.totalSlots} are free. '
        'It is ${Formatters.distance(loc.distanceKm)} away at '
        '${Formatters.currency(loc.pricePerHour)}/hour.';
  }

  String _priceAnswer() {
    final loc = _bestMatch();
    final hourly = loc.pricePerHour;
    return 'At ${loc.name}, parking costs ${Formatters.currency(hourly)} per hour. '
        'A 2-hour stay would be ${Formatters.currency(hourly * 2)} plus a small service fee. '
        'For budget parking, consider a cheaper location like '
        '${_parkingService.cheapest.first.name}.';
  }

  String _facilitiesAnswer() {
    final loc = _bestMatch();
    return '${loc.name} offers: ${loc.facilities.join(', ')}. '
        'It is ${Formatters.distance(loc.distanceKm)} away with '
        '${loc.availableSlots} slots available.';
  }

  String _availableAnswer() {
    final open = _parkingService.all
        .where((l) => l.isOpen && l.availableSlots > 0)
        .map((l) =>
            '${l.name} (${l.availableSlots} free)')
        .join(', ');
    return 'Right now these parking locations are available near you: $open. '
        'Would you like me to recommend the best one?';
  }

  String _defaultAnswer() {
    return 'I can help you find the best parking. Try asking things like '
        '"Find the best parking for me", "Which parking is closest?", '
        '"Which parking has the most empty slots?" or '
        '"How much will parking cost?".';
  }

  Future<void> _think() async {
    await Future<void>.delayed(const Duration(milliseconds: 700));
  }
}

/// Facade over an [AiEngine]. The UI only talks to this class, so swapping
/// LocalAiEngine for a remote engine later requires no screen changes.
class AIService {
  final AiEngine _engine;

  AIService({AiEngine? engine}) : _engine = engine ?? LocalAiEngine();

  Future<String> getRecommendation() => _engine.getRecommendation();

  Future<String> respondToMessage(String message) =>
      _engine.respondToMessage(message);
}