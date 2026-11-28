import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class Ride {
  final int? id;
  final String userId;
  final String driverName;
  final double rating;
  final String vehicle;
  final String fromLocation;
  final String toLocation;
  final double? fromLatitude;
  final double? fromLongitude;
  final double? toLatitude;
  final double? toLongitude;
  final String date;
  final String time;
  final int seatsAvailable;
  final double price;

  const Ride({
    this.id,
    this.userId = 'demo-driver',
    required this.driverName,
    required this.rating,
    required this.vehicle,
    required this.fromLocation,
    required this.toLocation,
    this.fromLatitude,
    this.fromLongitude,
    this.toLatitude,
    this.toLongitude,
    required this.date,
    required this.time,
    required this.seatsAvailable,
    required this.price,
  });

  factory Ride.fromMap(Map<String, Object?> map) {
    return Ride(
      id: map['id'] as int?,
      userId: (map['userId'] as String?) ?? 'demo-driver',
      driverName: map['driverName'] as String,
      rating: (map['rating'] as num).toDouble(),
      vehicle: map['vehicle'] as String,
      fromLocation: map['fromLocation'] as String,
      toLocation: map['toLocation'] as String,
      fromLatitude: (map['fromLatitude'] as num?)?.toDouble(),
      fromLongitude: (map['fromLongitude'] as num?)?.toDouble(),
      toLatitude: (map['toLatitude'] as num?)?.toDouble(),
      toLongitude: (map['toLongitude'] as num?)?.toDouble(),
      date: map['date'] as String,
      time: map['time'] as String,
      seatsAvailable: map['seatsAvailable'] as int,
      price: (map['price'] as num).toDouble(),
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'userId': userId,
      'driverName': driverName,
      'rating': rating,
      'vehicle': vehicle,
      'fromLocation': fromLocation,
      'toLocation': toLocation,
      'fromLatitude': fromLatitude,
      'fromLongitude': fromLongitude,
      'toLatitude': toLatitude,
      'toLongitude': toLongitude,
      'date': date,
      'time': time,
      'seatsAvailable': seatsAvailable,
      'price': price,
    };
  }

  String get initials {
    final parts = driverName.trim().split(RegExp(r'\s+'));
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  Color get avatarColor {
    const colors = [
      AppColors.primary,
      AppColors.accent,
      AppColors.primaryDark,
      AppColors.success,
    ];
    return colors[(driverName.codeUnitAt(0)) % colors.length];
  }
}
