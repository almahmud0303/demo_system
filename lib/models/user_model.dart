import 'package:cloud_firestore/cloud_firestore.dart';

/// User roles in the application.
/// - [patient]: Regular user, can sign up directly and access patient features.
/// - [doctor]: Medical professional, requires admin approval + re-auth to access.
/// - [admin]: Administrator, requires approval (for new admins) + re-auth to access.
enum UserRole {
  patient,
  doctor,
  admin,
}

/// Approval status for Doctor and Admin roles.
/// - [pending]: Waiting for an admin to approve the account.
/// - [approved]: Can access the app (after re-authentication).
/// - [rejected]: Admin rejected the account.
enum ApprovalStatus {
  pending,
  approved,
  rejected,
}

/// Model representing a user in Firestore.
/// Stored in the `users` collection with document ID = Firebase Auth UID.
class AppUser {
  final String id;
  final String email;
  final String? displayName;
  final UserRole role;
  final ApprovalStatus approvalStatus;
  final DateTime createdAt;
  final String? approvedBy; // Admin UID who approved (for doctors/new admins)
  final bool hasSecurityPasskey; // True if security passkey was set (Doctor/Admin only)

  const AppUser({
    required this.id,
    required this.email,
    this.displayName,
    required this.role,
    required this.approvalStatus,
    required this.createdAt,
    this.approvedBy,
    this.hasSecurityPasskey = false,
  });

  /// Convert Firestore document to AppUser.
  factory AppUser.fromMap(String id, Map<String, dynamic> map) {
    return AppUser(
      id: id,
      email: map['email'] as String? ?? '',
      displayName: map['displayName'] as String?,
      role: UserRole.values.firstWhere(
        (r) => r.name == map['role'],
        orElse: () => UserRole.patient,
      ),
      approvalStatus: ApprovalStatus.values.firstWhere(
        (s) => s.name == map['approvalStatus'],
        orElse: () => ApprovalStatus.pending,
      ),
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      approvedBy: map['approvedBy'] as String?,
      hasSecurityPasskey: (map['securityPasskeyHash'] as String?) != null &&
          (map['securityPasskeyHash'] as String).isNotEmpty,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'email': email,
      'displayName': displayName,
      'role': role.name,
      'approvalStatus': approvalStatus.name,
      'createdAt': Timestamp.fromDate(createdAt),
      if (approvedBy != null) 'approvedBy': approvedBy,
    };
  }

  /// Doctor and Admin need extra protection (re-auth + approval).
  bool get requiresExtraProtection => role == UserRole.doctor || role == UserRole.admin;

  /// Can access the app (approved and passed re-auth).
  bool get canAccess => approvalStatus == ApprovalStatus.approved;
}
