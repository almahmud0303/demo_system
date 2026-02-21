import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_model.dart';
import 'passkey_service.dart';

/// Handles all Firebase Auth and Firestore user operations.
/// - Sign up, login, logout
/// - Fetch/create user profile with role
/// - Admin approval for Doctor/Admin roles
/// - Re-authentication (extra protection for Doctor/Admin)
class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static const String _usersCollection = 'users';

  /// Get current Firebase User (null if not logged in).
  User? get currentUser => _auth.currentUser;

  /// Auth state changes stream (for listening to login/logout).
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Sign up with email and password, then create user document with role.
  /// [securityPasskey] is required for Doctor and Admin - a separate passkey for extra protection.
  Future<void> signUp({
    required String email,
    required String password,
    required String displayName,
    required UserRole role,
    String? securityPasskey,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    final user = credential.user;
    if (user == null) throw Exception('Sign up failed');

    // Patients get approved automatically. Doctor and Admin need approval.
    final approvalStatus = role == UserRole.patient
        ? ApprovalStatus.approved
        : ApprovalStatus.pending;

    final data = <String, dynamic>{
      'email': email,
      'displayName': displayName,
      'role': role.name,
      'approvalStatus': approvalStatus.name,
      'createdAt': FieldValue.serverTimestamp(),
    };

    // Store hashed security passkey for Doctor and Admin (different from login password).
    if ((role == UserRole.doctor || role == UserRole.admin) &&
        securityPasskey != null &&
        securityPasskey.isNotEmpty) {
      data['securityPasskeyHash'] = hashPasskey(user.uid, securityPasskey);
    }

    await _firestore.collection(_usersCollection).doc(user.uid).set(data);
  }

  /// Sign in with email and password.
  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  /// Sign out.
  Future<void> signOut() async {
    await _auth.signOut();
  }

  /// Set the security passkey for users who don't have one (e.g. first admin, migrated users).
  Future<void> setSecurityPasskey(String passkey) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('Not logged in');
    if (passkey.length < 4) throw Exception('Passkey must be at least 4 characters');

    final hash = hashPasskey(user.uid, passkey);
    await _firestore.collection(_usersCollection).doc(user.uid).update({
      'securityPasskeyHash': hash,
    });
  }

  /// Verify the security passkey (second passkey, different from login password).
  /// Used as extra protection for Doctor/Admin.
  /// Throws if passkey is wrong or not set.
  Future<void> verifySecurityPasskey(String passkey) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('Not logged in');

    final doc =
        await _firestore.collection(_usersCollection).doc(user.uid).get();
    if (!doc.exists) throw Exception('User profile not found');

    final storedHash = doc.data()?['securityPasskeyHash'] as String?;
    if (storedHash == null || storedHash.isEmpty) {
      throw Exception('Security passkey not set. Please contact support.');
    }

    if (!verifyPasskey(user.uid, storedHash, passkey)) {
      throw Exception('Incorrect security passkey');
    }
  }

  /// Fetch the current user's profile from Firestore.
  Future<AppUser?> getCurrentUserProfile() async {
    final user = _auth.currentUser;
    if (user == null) return null;

    final doc = await _firestore.collection(_usersCollection).doc(user.uid).get();
    if (!doc.exists) return null;

    return AppUser.fromMap(doc.id, doc.data()!);
  }

  /// Stream the current user's profile (for real-time updates, e.g. approval).
  Stream<AppUser?> streamCurrentUserProfile() {
    final user = _auth.currentUser;
    if (user == null) return Stream.value(null);

    return _firestore
        .collection(_usersCollection)
        .doc(user.uid)
        .snapshots()
        .map((snap) {
      if (!snap.exists) return null;
      return AppUser.fromMap(snap.id, snap.data()!);
    });
  }

  /// Admin approves a pending user (Doctor or Admin).
  Future<void> approveUser(String userId) async {
    final admin = _auth.currentUser;
    if (admin == null) throw Exception('Not logged in');

    await _firestore.collection(_usersCollection).doc(userId).update({
      'approvalStatus': ApprovalStatus.approved.name,
      'approvedBy': admin.uid,
      'approvedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Admin rejects a pending user.
  Future<void> rejectUser(String userId) async {
    await _firestore.collection(_usersCollection).doc(userId).update({
      'approvalStatus': 'rejected',
    });
  }

  /// Fetch all pending users (for Admin screen).
  Stream<List<AppUser>> streamPendingUsers() {
    return _firestore
        .collection(_usersCollection)
        .where('approvalStatus', isEqualTo: 'pending')
        .snapshots()
        .map((snap) {
      return snap.docs
          .map((doc) => AppUser.fromMap(doc.id, doc.data()))
          .toList();
    });
  }
}
