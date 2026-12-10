import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/auth_service.dart';
import '../services/firestore_service.dart';

final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService();
});

final authStateProvider = StreamProvider<String?>((ref) {
  return ref.watch(authServiceProvider).uidChanges();
});

final firestoreServiceProvider = Provider<FirestoreService>((ref) {
  final uid = ref.watch(authStateProvider).value;
  return FirestoreService(uid);
});

/// Login / register / logout actions. The state is "busy": true while a
/// request is running, so the button can show a spinner.
class AuthController extends Notifier<bool> {
  @override
  bool build() => false;

  Future<String?> signIn(String email, String password) async {
    state = true;
    final error = await ref.read(authServiceProvider).signIn(email, password);
    if (ref.mounted) state = false;
    return error;
  }

  Future<String?> register(String name, String email, String password) async {
    state = true;
    final error = await ref
        .read(authServiceProvider)
        .register(name, email, password);
    if (ref.mounted) state = false;
    return error;
  }

  void signOut() => ref.read(authServiceProvider).signOut();
}

final authControllerProvider = NotifierProvider<AuthController, bool>(
  AuthController.new,
);
