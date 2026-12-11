import 'package:cloud_firestore/cloud_firestore.dart';

/// One medicine from the AI plan (the proxy's `medicines[]`).
class PlanMedicine {
  const PlanMedicine({
    required this.name,
    required this.genericName,
    required this.purpose,
    required this.dose,
    required this.howToTake,
    required this.sideEffects,
    required this.source,
  });

  final String name;
  final String genericName;
  final String purpose;
  final String dose;
  final String howToTake;
  final String sideEffects;
  final String source;

  factory PlanMedicine.fromMap(Map<String, dynamic> map) {
    return PlanMedicine(
      name: map['name'] ?? '',
      genericName: map['genericName'] ?? '',
      purpose: map['purpose'] ?? '',
      dose: map['dose'] ?? '',
      howToTake: map['howToTake'] ?? '',
      sideEffects: map['sideEffects'] ?? '',
      source: map['source'] ?? 'ai',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'genericName': genericName,
      'purpose': purpose,
      'dose': dose,
      'howToTake': howToTake,
      'sideEffects': sideEffects,
      'source': source,
    };
  }
}

/// users/{uid}/visits/{id}
class Visit {
  const Visit({
    required this.id,
    required this.title,
    required this.doctorName,
    required this.visitDate,
    required this.kind,
    required this.source,
    required this.status,
    required this.localPath,
    required this.notes,
    required this.summary,
    required this.watchFor,
    required this.questions,
    required this.medicines,
    required this.createdAt,
    this.error = '',
  });

  final String id;
  final String title;
  final String doctorName;
  final DateTime visitDate;
  final String kind;
  final String source;
  final String status;
  final String? localPath;
  final String notes;
  final String summary;
  final List<String> watchFor;
  final List<String> questions;
  final List<PlanMedicine> medicines;
  final DateTime createdAt;

  /// Why the last translation failed; '' when it didn't.
  final String error;

  /// A copy with only the fields that translating changes.
  Visit copyWith({
    String? status,
    String? summary,
    List<String>? watchFor,
    List<String>? questions,
    List<PlanMedicine>? medicines,
    String? error,
  }) {
    return Visit(
      id: id,
      title: title,
      doctorName: doctorName,
      visitDate: visitDate,
      kind: kind,
      source: source,
      status: status ?? this.status,
      localPath: localPath,
      notes: notes,
      summary: summary ?? this.summary,
      watchFor: watchFor ?? this.watchFor,
      questions: questions ?? this.questions,
      medicines: medicines ?? this.medicines,
      createdAt: createdAt,
      error: error ?? this.error,
    );
  }

  factory Visit.fromMap(Map<String, dynamic> map, String id) {
    final medicines = (map['medicines'] as List? ?? [])
        .map((m) => PlanMedicine.fromMap(Map<String, dynamic>.from(m)))
        .toList();
    return Visit(
      id: id,
      title: map['title'] ?? '',
      doctorName: map['doctorName'] ?? '',
      visitDate: (map['visitDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      kind: map['kind'] ?? 'prescription',
      source: map['source'] ?? 'manual',
      status: map['status'] ?? 'manual',
      localPath: map['localPath'],
      notes: map['notes'] ?? '',
      summary: map['summary'] ?? '',
      watchFor: List<String>.from(map['watchFor'] ?? []),
      questions: List<String>.from(map['questions'] ?? []),
      medicines: medicines,
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      error: map['error'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'doctorName': doctorName,
      'visitDate': Timestamp.fromDate(visitDate),
      'kind': kind,
      'source': source,
      'status': status,
      'localPath': localPath,
      'notes': notes,
      'summary': summary,
      'watchFor': watchFor,
      'questions': questions,
      'medicines': medicines.map((m) => m.toMap()).toList(),
      'createdAt': Timestamp.fromDate(createdAt),
      'error': error,
    };
  }

  @override
  String toString() => 'Visit(title: $title, status: $status)';
}
