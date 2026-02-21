import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';

/// Provider for AuthService (singleton).
final authServiceProvider = Provider<AuthService>((ref) => AuthService());

/// Tracks whether Doctor/Admin has completed re-authentication this session.
/// When true, they've entered their password again and can access the app.
final reAuthCompletedProvider =
    NotifierProvider<ReAuthCompletedNotifier, bool>(ReAuthCompletedNotifier.new);

class ReAuthCompletedNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void setCompleted(bool value) => state = value;
}

/// Stream of the current user's Firestore profile.
/// Combines auth state + user document for role-based logic.
final authStateProvider = StreamProvider<AppUser?>((ref) async* {
  final authService = ref.watch(authServiceProvider);
  final user = authService.currentUser;
  if (user == null) {
    yield null;
    return;
  }
  await for (final profile in authService.streamCurrentUserProfile()) {
    yield profile;
  }
});
