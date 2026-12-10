import 'package:cloud_firestore/cloud_firestore.dart';

/// users/{uid}/medications/{id}
class Medication {
  const Medication({
    required this.id,
    required this.name,
    required this.purpose,
    required this.dose,
    required this.amount,
    required this.instructions,
    required this.times,
    required this.startDate,
    required this.visitId,
    required this.confirmed,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String purpose;
  final String dose;
  final String amount;
  final String instructions;
  final List<String> times;
  final DateTime startDate;
  final String? visitId;
  final bool confirmed;
  final DateTime createdAt;

  factory Medication.fromMap(Map<String, dynamic> map, String id) {
    return Medication(
      id: id,
      name: map['name'] ?? '',
      purpose: map['purpose'] ?? '',
      dose: map['dose'] ?? '',
      amount: map['amount'] ?? '',
      instructions: map['instructions'] ?? '',
      times: List<String>.from(map['times'] ?? []),
      startDate: (map['startDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      visitId: map['visitId'],
      confirmed: map['confirmed'] ?? false,
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'purpose': purpose,
      'dose': dose,
      'amount': amount,
      'instructions': instructions,
      'times': times,
      'startDate': Timestamp.fromDate(startDate),
      'visitId': visitId,
      'confirmed': confirmed,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  @override
  String toString() => 'Medication(name: $name, times: $times)';
}
