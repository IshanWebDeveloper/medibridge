import 'package:cloud_firestore/cloud_firestore.dart';

/// One question to ask at the appointment. Stored as a list inside the
/// appointment document, not as its own collection.
class Question {
  const Question({required this.text, required this.asked});

  final String text;
  final bool asked;

  factory Question.fromMap(Map<String, dynamic> map) {
    return Question(text: map['text'] ?? '', asked: map['asked'] ?? false);
  }

  Map<String, dynamic> toMap() => {'text': text, 'asked': asked};
}

/// users/{uid}/appointments/{id}
class Appointment {
  const Appointment({
    required this.id,
    required this.dateTime,
    required this.doctorName,
    required this.place,
    required this.notes,
    required this.questions,
  });

  final String id;
  final DateTime dateTime;
  final String doctorName;
  final String place;
  final String notes;
  final List<Question> questions;

  int get askedCount => questions.where((q) => q.asked).length;

  factory Appointment.fromMap(Map<String, dynamic> map, String id) {
    final questions = (map['questions'] as List? ?? [])
        .map((q) => Question.fromMap(Map<String, dynamic>.from(q)))
        .toList();
    return Appointment(
      id: id,
      dateTime: (map['dateTime'] as Timestamp?)?.toDate() ?? DateTime.now(),
      doctorName: map['doctorName'] ?? '',
      place: map['place'] ?? '',
      notes: map['notes'] ?? '',
      questions: questions,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'dateTime': Timestamp.fromDate(dateTime),
      'doctorName': doctorName,
      'place': place,
      'notes': notes,
      'questions': questions.map((q) => q.toMap()).toList(),
    };
  }

  @override
  String toString() => 'Appointment(doctor: $doctorName, at: $dateTime)';
}
