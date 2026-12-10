import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/medication.dart';
import 'auth_provider.dart';

final medicationsProvider = StreamProvider<List<Medication>>((ref) {
  return ref.watch(firestoreServiceProvider).watchMedications();
});

/// Save and delete. No state of its own, so the state type is void.
/// Writes are fired, not awaited (see FirestoreService).
class MedicationActions extends Notifier<void> {
  @override
  void build() {}

  void save(Medication med) {
    ref.read(firestoreServiceProvider).saveMedication(med);
  }

  void delete(String id) {
    ref.read(firestoreServiceProvider).deleteMedication(id);
  }
}

final medicationActionsProvider = NotifierProvider<MedicationActions, void>(
  MedicationActions.new,
);
