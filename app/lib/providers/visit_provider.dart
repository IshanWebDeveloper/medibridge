import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/visit.dart';
import '../services/api_service.dart';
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

  Future<bool> retakePhoto(Visit visit, {bool fromGallery = false}) async {
    final photos = ref.read(photoServiceProvider);
    final path = fromGallery
        ? await photos.pickFromGallery()
        : await photos.takePhoto();
    if (path == null) return false;

    final oldPath = visit.localPath;
    save(
      visit.copyWith(
        localPath: path,
        status: 'waiting',
        error: '',
        summary: '',
        medicines: [],
        watchFor: [],
        questions: [],
      ),
    );
    if (oldPath != null) photos.deletePhoto(oldPath);
    return true;
  }
}

final visitActionsProvider = NotifierProvider<VisitActions, void>(
  VisitActions.new,
);

final photoServiceProvider = Provider((ref) => PhotoService());

final apiServiceProvider = Provider((ref) => ApiService());

class TranslateController extends Notifier<String?> {
  @override
  String? build() => null;

  Future<void> translate(Visit visit) async {
    final path = visit.localPath;
    if (path == null || state != null) return;
    state = visit.id;

    final actions = ref.read(visitActionsProvider.notifier);
    try {
      final data = await ref.read(apiServiceProvider).translate(path);
      final medicines = (data['medicines'] as List)
          .map((m) => PlanMedicine.fromMap(Map<String, dynamic>.from(m)))
          .toList();
      actions.save(
        visit.copyWith(
          status: 'ready',
          summary: data['summary'] as String,
          medicines: medicines,
          watchFor: List<String>.from(data['watchFor'] ?? []),
          questions: List<String>.from(data['questions'] ?? []),
          error: '',
        ),
      );
    } on TranslateException catch (e) {
      actions.save(visit.copyWith(status: 'failed', error: e.message));
    } catch (e) {
      actions.save(
        visit.copyWith(status: 'failed', error: "Couldn't read this photo"),
      );
    }
    if (ref.mounted) state = null;
  }
}

final translateControllerProvider =
    NotifierProvider<TranslateController, String?>(TranslateController.new);
