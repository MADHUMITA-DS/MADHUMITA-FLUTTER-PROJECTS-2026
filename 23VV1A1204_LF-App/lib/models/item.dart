enum ItemType { lost, found }
enum ItemStatus {
  lost,
  found,
  recovered;

  bool get isRecovered => this == ItemStatus.recovered;
}

class Item {
  final String id;
  final String title;
  final String description;
  final ItemType type;
  final String category;
  final String? imagePath;
  final DateTime date;
  final String? time;
  final String location;
  final String city;
  final String? landmark;
  final String? color;
  final String? brand;
  final String? identifyingDetails;
  final String? reward;
  final String contactPreference;
  final ItemStatus status;
  final String postedById;
  final String postedByName;
  final DateTime postedAt;
  final double? latitude;
  final double? longitude;

  Item({
    required this.id,
    required this.title,
    required this.description,
    required this.type,
    required this.category,
    this.imagePath,
    required this.date,
    this.time,
    required this.location,
    required this.city,
    this.landmark,
    this.color,
    this.brand,
    this.identifyingDetails,
    this.reward,
    this.contactPreference = 'App Message',
    this.status = ItemStatus.lost,
    required this.postedById,
    required this.postedByName,
    required this.postedAt,
    this.latitude,
    this.longitude,
  });

  Item copyWith({
    String? id,
    String? title,
    String? description,
    ItemType? type,
    String? category,
    String? imagePath,
    DateTime? date,
    String? time,
    String? location,
    String? city,
    String? landmark,
    String? color,
    String? brand,
    String? identifyingDetails,
    String? reward,
    String? contactPreference,
    ItemStatus? status,
    String? postedById,
    String? postedByName,
    DateTime? postedAt,
    double? latitude,
    double? longitude,
  }) {
    return Item(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      type: type ?? this.type,
      category: category ?? this.category,
      imagePath: imagePath ?? this.imagePath,
      date: date ?? this.date,
      time: time ?? this.time,
      location: location ?? this.location,
      city: city ?? this.city,
      landmark: landmark ?? this.landmark,
      color: color ?? this.color,
      brand: brand ?? this.brand,
      identifyingDetails: identifyingDetails ?? this.identifyingDetails,
      reward: reward ?? this.reward,
      contactPreference: contactPreference ?? this.contactPreference,
      status: status ?? this.status,
      postedById: postedById ?? this.postedById,
      postedByName: postedByName ?? this.postedByName,
      postedAt: postedAt ?? this.postedAt,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'type': type.index,
      'category': category,
      'imagePath': imagePath,
      'date': date.toIso8601String(),
      'time': time,
      'location': location,
      'city': city,
      'landmark': landmark,
      'color': color,
      'brand': brand,
      'identifyingDetails': identifyingDetails,
      'reward': reward,
      'contactPreference': contactPreference,
      'status': status.index,
      'postedById': postedById,
      'postedByName': postedByName,
      'postedAt': postedAt.toIso8601String(),
      'latitude': latitude,
      'longitude': longitude,
    };
  }

  factory Item.fromMap(Map<String, dynamic> map) {
    return Item(
      id: map['id'] ?? '',
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      type: ItemType.values[map['type'] ?? 0],
      category: map['category'] ?? '',
      imagePath: map['imagePath'],
      date: DateTime.parse(map['date']),
      time: map['time'],
      location: map['location'] ?? '',
      city: map['city'] ?? '',
      landmark: map['landmark'],
      color: map['color'],
      brand: map['brand'],
      identifyingDetails: map['identifyingDetails'],
      reward: map['reward'],
      contactPreference: map['contactPreference'] ?? 'App Message',
      status: ItemStatus.values[map['status'] ?? 0],
      postedById: map['postedById'] ?? '',
      postedByName: map['postedByName'] ?? '',
      postedAt: DateTime.parse(map['postedAt']),
      latitude: map['latitude'],
      longitude: map['longitude'],
    );
  }
}
