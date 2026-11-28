import 'enums.dart';

class Benefit {
  const Benefit({
    required this.id,
    required this.category,
    required this.title,
    this.discountDescription = '',
    this.eligibility = '',
    this.howToAvail = '',
    this.verificationDocType = '',
  });

  final String id;
  final BenefitCategory category;
  final String title;
  final String discountDescription;
  final String eligibility;
  final String howToAvail;
  final String verificationDocType;

  factory Benefit.fromJson(Map<String, dynamic> json) {
    return Benefit(
      id: json['id'] as String? ?? '',
      category: BenefitCategory.fromName(json['category'] as String?),
      title: json['title'] as String? ?? '',
      discountDescription: json['discountDescription'] as String? ?? '',
      eligibility: json['eligibility'] as String? ?? '',
      howToAvail: json['howToAvail'] as String? ?? '',
      verificationDocType: json['verificationDocType'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'category': category.name,
      'title': title,
      'discountDescription': discountDescription,
      'eligibility': eligibility,
      'howToAvail': howToAvail,
      'verificationDocType': verificationDocType,
    };
  }

  Benefit copyWith({
    String? id,
    BenefitCategory? category,
    String? title,
    String? discountDescription,
    String? eligibility,
    String? howToAvail,
    String? verificationDocType,
  }) {
    return Benefit(
      id: id ?? this.id,
      category: category ?? this.category,
      title: title ?? this.title,
      discountDescription: discountDescription ?? this.discountDescription,
      eligibility: eligibility ?? this.eligibility,
      howToAvail: howToAvail ?? this.howToAvail,
      verificationDocType: verificationDocType ?? this.verificationDocType,
    );
  }

  @override
  String toString() => 'Benefit(id: $id, title: $title)';
}