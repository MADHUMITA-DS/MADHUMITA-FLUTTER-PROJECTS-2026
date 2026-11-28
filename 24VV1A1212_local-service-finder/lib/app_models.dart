import 'package:flutter/material.dart';

class Service {
  const Service(this.name, this.icon, this.color, this.count);
  final String name;
  final IconData icon;
  final Color color;
  final String count;
}

const services = [
  Service(
    'Home repair',
    Icons.handyman_outlined,
    Color(0xFFE9F5F1),
    '124 pros',
  ),
  Service(
    'Electrical',
    Icons.electrical_services_outlined,
    Color(0xFFFFE6B8),
    '52 pros',
  ),
  Service(
    'Cleaning',
    Icons.cleaning_services_outlined,
    Color(0xFFFFF1D9),
    '86 pros',
  ),
  Service('Beauty', Icons.spa_outlined, Color(0xFFF5E7F5), '63 pros'),
  Service('Tutoring', Icons.menu_book_outlined, Color(0xFFE8EEFA), '41 pros'),
  Service(
    'Moving',
    Icons.local_shipping_outlined,
    Color(0xFFFFE6E0),
    '29 pros',
  ),
  Service('Pet care', Icons.pets_outlined, Color(0xFFE8F4E2), '38 pros'),
];

class Provider {
  const Provider(
    this.name,
    this.job,
    this.rating,
    this.distance,
    this.image,
    this.tag, {
    this.reviewCount = 0,
    this.responseTime = 'Usually responds within 1 hour',
    this.availability = 'Available this week',
    this.specialties = const [],
  });
  final String name;
  final String job;
  final String rating;
  final String distance;
  final String image;
  final String tag;
  final int reviewCount;
  final String responseTime;
  final String availability;
  final List<String> specialties;
}

const providers = [
  Provider(
    'Maya’s Home Care',
    'Home repair & maintenance',
    '4.9',
    '0.8 mi',
    'photo-1556912173-3bb406ef7e77',
    'Top rated',
    reviewCount: 128,
    responseTime: 'Usually responds within 30 minutes',
    availability: 'Available today',
    specialties: ['Furniture assembly', 'Wall mounting', 'General maintenance'],
  ),
  Provider(
    'Voltwise Electricals',
    'Electrical repairs & installations',
    '4.9',
    '1.0 mi',
    'photo-1621905252507-b35492cc74b4',
    'Available today',
    reviewCount: 94,
    responseTime: 'Usually responds within 15 minutes',
    availability: 'Available today',
    specialties: ['Wiring & rewiring', 'Fan installation', 'Circuit repairs'],
  ),
  Provider(
    'Aria Clean Co.',
    'Deep cleaning & organizing',
    '4.8',
    '1.2 mi',
    'photo-1581578731548-c64695cc6952',
    'Available today',
    reviewCount: 76,
    responseTime: 'Usually responds within 1 hour',
    availability: 'Available tomorrow',
    specialties: ['Deep cleaning', 'Move-out cleaning', 'Home organization'],
  ),
  Provider(
    'Luna Beauty Studio',
    'Hair, nails & skincare',
    '5.0',
    '1.6 mi',
    'photo-1560066984-138dadb4c035',
    'Top rated',
    reviewCount: 211,
    responseTime: 'Usually responds within 2 hours',
    availability: 'Next available Monday',
    specialties: ['Hair styling', 'Nails', 'Skincare'],
  ),
  Provider(
    'Paws & Paths',
    'Pet care, sitting, walking & grooming',
    '4.9',
    '1.1 mi',
    'photo-1558788353-4ff0802cfb7f',
    'Available today',
    reviewCount: 117,
    responseTime: 'Usually responds within 20 minutes',
    availability: 'Available today',
    specialties: ['Dog walking', 'Pet sitting', 'Bath & grooming'],
  ),
  Provider(
    'BrightMind Tutors',
    'Tutoring for math, science & languages',
    '4.8',
    '1.8 mi',
    'photo-1544717305-2782549b5136',
    'Top rated',
    reviewCount: 82,
    responseTime: 'Usually responds within 1 hour',
    availability: 'Available after 4:00 PM',
    specialties: ['Math tutoring', 'Science tutoring', 'Exam preparation'],
  ),
  Provider(
    'SwiftMove Local',
    'Moving for homes and offices',
    '4.7',
    '2.1 mi',
    'photo-1600518464441-9154a4dea21b',
    'Available tomorrow',
    reviewCount: 64,
    responseTime: 'Usually responds within 45 minutes',
    availability: 'Next available tomorrow',
    specialties: [
      'Packing & unpacking',
      'Furniture moving',
      'Loading & unloading',
    ],
  ),
];
