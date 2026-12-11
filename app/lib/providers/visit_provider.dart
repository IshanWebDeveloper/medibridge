import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/visit.dart';
import '../services/photo_service.dart';
import 'auth_provider.dart';

final visitsProvider = StreamProvider<List<Visit>>((ref) {
  return ref.watch(firestoreServiceProvider).watchVisits();
});

/// The text in the Visits search box.
class VisitSearch extends Notifier<String> {
  @override
  String build() => '';

  void set(String query) => state = query;
}

final visitSearchProvider = NotifierProvider<VisitSearch, String>(
  VisitSearch.new,
);

final filteredVisitsProvider = Provider<AsyncValue<List<Visit>>>((ref) {
  final query = ref.watch(visitSearchProvider).trim().toLowerCase();
  return ref.watch(visitsProvider).whenData((visits) {
    if (query.isEmpty) return visits;
    return visits
        .where(
          (v) =>
              v.title.toLowerCase().contains(query) ||
              v.doctorName.toLowerCase().contains(query),
        )
        .toList();
  });
});

class VisitActions extends Notifier<void> {
  @override
  void build() {}

  void save(Visit visit) => ref.read(firestoreServiceProvider).saveVisit(visit);

  void delete(String id) => ref.read(firestoreServiceProvider).deleteVisit(id);
}

final visitActionsProvider = NotifierProvider<VisitActions, void>(
  VisitActions.new,
);

final photoServiceProvider = Provider((ref) => PhotoService());
