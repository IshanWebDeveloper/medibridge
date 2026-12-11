import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/appointment.dart';
import 'auth_provider.dart';

/// All appointments, oldest first, live from Firestore.
final appointmentsProvider = StreamProvider<List<Appointment>>((ref) {
  return ref.watch(firestoreServiceProvider).watchAppointments();
});

class AppointmentActions extends Notifier<void> {
  @override
  void build() {}

  void save(Appointment appointment) =>
      ref.read(firestoreServiceProvider).saveAppointment(appointment);

  void delete(String id) =>
      ref.read(firestoreServiceProvider).deleteAppointment(id);

  /// Adds a question (for example one the AI suggested) to an appointment.
  void addQuestion(Appointment appointment, String text) {
    final questions = [
      ...appointment.questions,
      Question(text: text, asked: false),
    ];
    save(
      Appointment(
        id: appointment.id,
        dateTime: appointment.dateTime,
        doctorName: appointment.doctorName,
        place: appointment.place,
        notes: appointment.notes,
        questions: questions,
      ),
    );
  }
}

final appointmentActionsProvider = NotifierProvider<AppointmentActions, void>(
  AppointmentActions.new,
);
