import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:animalrescue/models/animal_listing.dart';
import 'package:animalrescue/models/rescue_pet.dart';
import 'package:animalrescue/models/rescue_report.dart';

class AnimalRescueDatabase {
  AnimalRescueDatabase._({
    this._listingBox,
    this._reportBox,
    this._memoryListings,
    this._memoryReports,
  });

  static const _listingBoxName = 'animal_rescue_listings_v1';
  static const _reportBoxName = 'animal_rescue_reports_v1';

  final Box<String>? _listingBox;
  final Box<String>? _reportBox;
  final Map<String, String>? _memoryListings;
  final Map<String, String>? _memoryReports;

  factory AnimalRescueDatabase.inMemory() {
    return AnimalRescueDatabase._(memoryListings: {}, memoryReports: {});
  }

  static Future<AnimalRescueDatabase> open() async {
    await Hive.initFlutter();
    return _openBoxes();
  }

  static Future<AnimalRescueDatabase> openAt(String path) async {
    Hive.init(path);
    return _openBoxes();
  }

  static Future<AnimalRescueDatabase> _openBoxes() async {
    return AnimalRescueDatabase._(
      listingBox: await Hive.openBox<String>(_listingBoxName),
      reportBox: await Hive.openBox<String>(_reportBoxName),
    );
  }

  Future<void> close() async {
    await _listingBox?.close();
    await _reportBox?.close();
  }

  Future<List<AnimalListing>> loadListings() async {
    final values = _listingBox?.values ?? _memoryListings!.values;
    return values.map(_decodeListing).toList();
  }

  Future<void> saveListing(AnimalListing listing) async {
    final encoded = jsonEncode(_encodeListing(listing));
    if (_listingBox case final box?) {
      await box.put(listing.pet.id, encoded);
    } else {
      _memoryListings![listing.pet.id] = encoded;
    }
  }

  Future<List<RescueReport>> loadReports() async {
    final values = _reportBox?.values ?? _memoryReports!.values;
    return values.map(_decodeReport).toList()..sort(
      (first, second) => second.submittedAt.compareTo(first.submittedAt),
    );
  }

  Future<void> saveReport(RescueReport report) async {
    final encoded = jsonEncode({
      'id': report.id,
      'animalType': report.animalType,
      'location': report.location,
      'details': report.details,
      'submittedAt': report.submittedAt.toIso8601String(),
    });
    if (_reportBox case final box?) {
      await box.put(report.id, encoded);
    } else {
      _memoryReports![report.id] = encoded;
    }
  }

  Map<String, Object?> _encodeListing(AnimalListing listing) {
    final pet = listing.pet;
    return {
      'submittedBy': listing.submittedBy,
      'status': listing.status.name,
      'pet': {
        'id': pet.id,
        'name': pet.name,
        'type': pet.type,
        'breed': pet.breed,
        'age': pet.age,
        'gender': pet.gender,
        'location': pet.location,
        'emoji': pet.emoji,
        'background': pet.background.toARGB32(),
        'description': pet.description,
        'condition': pet.condition,
        'weightKg': pet.weightKg,
        'imageUrl': pet.imageUrl,
        'imageBytes': pet.imageBytes == null
            ? null
            : base64Encode(pet.imageBytes!),
      },
    };
  }

  AnimalListing _decodeListing(String value) {
    final data = jsonDecode(value) as Map<String, dynamic>;
    final petData = data['pet'] as Map<String, dynamic>;
    final statusName = data['status'] as String;
    final status = ListingStatus.values.firstWhere(
      (candidate) => candidate.name == statusName,
      orElse: () =>
          throw FormatException('Unknown listing status: $statusName'),
    );
    final image = petData['imageBytes'] as String?;
    return AnimalListing(
      submittedBy: data['submittedBy'] as String,
      status: status,
      pet: RescuePet(
        id: petData['id'] as String,
        name: petData['name'] as String,
        type: petData['type'] as String,
        breed: petData['breed'] as String,
        age: petData['age'] as String,
        gender: petData['gender'] as String,
        location: petData['location'] as String,
        emoji: petData['emoji'] as String,
        background: Color(petData['background'] as int),
        description: petData['description'] as String,
        condition: petData['condition'] as String,
        weightKg: (petData['weightKg'] as num).toDouble(),
        imageUrl: petData['imageUrl'] as String,
        imageBytes: image == null
            ? null
            : Uint8List.fromList(base64Decode(image)),
      ),
    );
  }

  RescueReport _decodeReport(String value) {
    final data = jsonDecode(value) as Map<String, dynamic>;
    return RescueReport(
      id: data['id'] as String,
      animalType: data['animalType'] as String,
      location: data['location'] as String,
      details: data['details'] as String,
      submittedAt: DateTime.parse(data['submittedAt'] as String),
    );
  }
}
