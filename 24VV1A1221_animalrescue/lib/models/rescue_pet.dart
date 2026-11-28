import 'dart:typed_data';

import 'package:flutter/material.dart';

class RescuePet {
  const RescuePet({
    required this.id,
    required this.name,
    required this.type,
    required this.breed,
    required this.age,
    required this.gender,
    required this.location,
    required this.emoji,
    required this.background,
    required this.description,
    required this.condition,
    required this.weightKg,
    required this.imageUrl,
    this.imageBytes,
  });

  final String id;
  final String name;
  final String type;
  final String breed;
  final String age;
  final String gender;
  final String location;
  final String emoji;
  final Color background;
  final String description;
  final String condition;
  final double weightKg;
  final String imageUrl;
  final Uint8List? imageBytes;
}

const rescuePets = [
  RescuePet(
    id: 'milo',
    name: 'Milo',
    type: 'Dog',
    breed: 'Golden mix',
    age: '2 years',
    gender: 'Male',
    location: 'Brooklyn, NY',
    emoji: '🐕',
    background: Color(0xFFE8CFAD),
    description: 'Milo is a cheerful, gentle soul who loves sunny walks and meeting new friends. He is vet checked, learning his manners, and ready to make a house feel like home.',
    condition: 'Healthy and vaccinated',
    weightKg: 24,
    imageUrl: 'https://images.unsplash.com/photo-1552053831-71594a27632d?auto=format&fit=crop&w=900&q=85',
  ),
  RescuePet(
    id: 'luna',
    name: 'Luna',
    type: 'Cat',
    breed: 'Domestic shorthair',
    age: '8 months',
    gender: 'Female',
    location: 'Queens, NY',
    emoji: '🐈',
    background: Color(0xFFD8DDE9),
    description: 'Luna is a curious little explorer with a soft purr and a big heart. She enjoys cozy naps, gentle play, and people who give her a little time to settle in.',
    condition: 'Healthy and vaccinated',
    weightKg: 3.8,
    imageUrl: 'https://images.unsplash.com/photo-1514888286974-6c03e2ca1dba?auto=format&fit=crop&w=900&q=85',
  ),
  RescuePet(
    id: 'pepper',
    name: 'Pepper',
    type: 'Dog',
    breed: 'Terrier mix',
    age: '3 years',
    gender: 'Female',
    location: 'Jersey City, NJ',
    emoji: '🐶',
    background: Color(0xFFF1D6CC),
    description: 'Pepper is a bright, affectionate companion who loves a good game and a comfy spot beside you. She is ready for her next chapter with a loving family.',
    condition: 'Healthy and vaccinated',
    weightKg: 12,
    imageUrl: 'https://images.unsplash.com/photo-1543466835-00a7907e9de1?auto=format&fit=crop&w=900&q=85',
  ),
  RescuePet(
    id: 'oliver',
    name: 'Oliver',
    type: 'Cat',
    breed: 'Tabby',
    age: '1 year',
    gender: 'Male',
    location: 'Manhattan, NY',
    emoji: '🐱',
    background: Color(0xFFD9E6D8),
    description: 'Oliver is a friendly tabby who appreciates kind words, toy mice, and a warm window seat. He is a sweet everyday companion looking for his forever person.',
    condition: 'Healthy and vaccinated',
    weightKg: 4.5,
    imageUrl: 'https://images.unsplash.com/photo-1573865526739-10659fec78a5?auto=format&fit=crop&w=900&q=85',
  ),
  RescuePet(
    id: 'poppy',
    name: 'Poppy',
    type: 'Other',
    breed: 'Holland lop rabbit',
    age: '1 year',
    gender: 'Female',
    location: 'Astoria, NY',
    emoji: '🐰',
    background: Color(0xFFF0E1BF),
    description: 'Poppy is a gentle bunny with a curious nose and a calm nature. She would love a safe indoor space and a family ready to learn all about rabbit care.',
    condition: 'Healthy',
    weightKg: 1.7,
    imageUrl: 'https://images.unsplash.com/photo-1585110396000-c9ffd4e4b308?auto=format&fit=crop&w=900&q=85',
  ),
  RescuePet(
    id: 'bear',
    name: 'Bear',
    type: 'Dog',
    breed: 'Labrador mix',
    age: '4 years',
    gender: 'Male',
    location: 'Brooklyn, NY',
    emoji: '🐻',
    background: Color(0xFFD9E1E9),
    description: 'Bear is a loyal, easygoing friend who is happiest on a relaxed walk or close by your side. His warm personality makes everyone he meets smile.',
    condition: 'Healthy and vaccinated',
    weightKg: 29,
    imageUrl: 'https://images.unsplash.com/photo-1518717758536-85ae29035b6d?auto=format&fit=crop&w=900&q=85',
  ),
];
