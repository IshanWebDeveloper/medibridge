import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/appointment.dart';
import '../models/medication.dart';
import '../models/visit.dart';
import '../models/dose_log.dart';

/// The only code that talks to Firestore. Everything lives under
/// users/{uid}, so one security rule protects all of it.
///
/// Writes are NOT awaited: offline, the Future only finishes when the server
/// answers. Firestore saves to the phone's cache straight away, so the
/// streams (and the screens) update at once and the data syncs later.
class FirestoreService {
  FirestoreService(this._uid);

  final _db = FirebaseFirestore.instance;
  final String? _uid;

  CollectionReference<Map<String, dynamic>> _col(String name) {
    return _db.collection('users').doc(_uid).collection(name);
  }

  Stream<List<Medication>> watchMedications() {
    if (_uid == null) return const Stream.empty();
    return _col('medications').orderBy('name').snapshots().map((snapshot) {
      return snapshot.docs
          .map((doc) => Medication.fromMap(doc.data(), doc.id))
          .toList();
    });
  }

  Stream<List<DoseLog>> watchDoseLogs(String dateKey) {
    if (_uid == null) return const Stream.empty();
    return _col('doseLogs')
        .where('dateKey', isEqualTo: dateKey)
        .orderBy('time')
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => DoseLog.fromMap(doc.data(), doc.id))
              .toList();
        });
  }

  void saveDoseLog(DoseLog doseLog) {
    if (doseLog.id.isEmpty) {
      _col('doseLogs').add(doseLog.toMap());
    } else {
      _col('doseLogs').doc(doseLog.id).set(doseLog.toMap());
    }
  }

  void saveMedication(Medication med) {
    if (med.id.isEmpty) {
      _col('medications').add(med.toMap());
    } else {
      _col('medications').doc(med.id).set(med.toMap());
    }
  }

  void deleteMedication(String id) {
    _col('medications').doc(id).delete();
  }

  Stream<List<Appointment>> watchAppointments() {
    if (_uid == null) return const Stream.empty();
    return _col('appointments').orderBy('dateTime').snapshots().map((snapshot) {
      return snapshot.docs
          .map((doc) => Appointment.fromMap(doc.data(), doc.id))
          .toList();
    });
  }

  void saveAppointment(Appointment appointment) {
    if (appointment.id.isEmpty) {
      _col('appointments').add(appointment.toMap());
    } else {
      _col('appointments').doc(appointment.id).set(appointment.toMap());
    }
  }

  void deleteAppointment(String id) {
    _col('appointments').doc(id).delete();
  }

  Stream<List<Visit>> watchVisits() {
    if (_uid == null) return const Stream.empty();
    return _col('visits')
        .orderBy('visitDate', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => Visit.fromMap(doc.data(), doc.id))
              .toList();
        });
  }

  void saveVisit(Visit visit) {
    if (visit.id.isEmpty) {
      _col('visits').add(visit.toMap());
    } else {
      _col('visits').doc(visit.id).set(visit.toMap());
    }
  }

  void deleteVisit(String id) {
    _col('visits').doc(id).delete();
  }
}
