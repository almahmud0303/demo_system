import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/user_model.dart';
import '../providers/auth_provider.dart';
import 'auth/login_screen.dart';
import 'shared/pending_approval_screen.dart';
import 'shared/reauth_screen.dart';
import 'shared/set_security_passkey_screen.dart';
import 'admin/admin_home_screen.dart';
import 'doctor/doctor_home_screen.dart';
import 'patient/patient_home_screen.dart';

/// Determines which screen to show based on auth state and role.
/// - Not logged in → LoginScreen
/// - Logged in, pending approval (Doctor/Admin) → PendingApprovalScreen
/// - Logged in, approved, needs re-auth (Doctor/Admin) → ReAuthScreen
/// - Logged in, approved, re-auth done → Role-specific home screen
class AuthWrapper extends ConsumerWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authAsync = ref.watch(authStateProvider);
    final reAuthCompleted = ref.watch(reAuthCompletedProvider);

    return authAsync.when(
      data: (user) {
        if (user == null) {
          return const LoginScreen();
        }

        // Rejected users: show message and sign out option
        if (user.approvalStatus == ApprovalStatus.rejected) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.cancel, size: 64, color: Colors.red),
                    const SizedBox(height: 16),
                    const Text(
                      'Your account has been rejected.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 18),
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: () async {
                        await ref.read(authServiceProvider).signOut();
                        ref.read(reAuthCompletedProvider.notifier).setCompleted(false);
                      },
                      child: const Text('Sign Out'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        // Pending approval (Doctor/Admin only; Patient is auto-approved)
        if (user.approvalStatus == ApprovalStatus.pending) {
          return PendingApprovalScreen(user: user);
        }

        // Extra protection: Doctor/Admin must enter security passkey
        if (user.requiresExtraProtection && !reAuthCompleted) {
          if (!user.hasSecurityPasskey) {
            return SetSecurityPasskeyScreen(
              user: user,
              onSuccess: () {
                ref.read(reAuthCompletedProvider.notifier).setCompleted(true);
              },
            );
          }
          return ReAuthScreen(
            user: user,
            onSuccess: () {
              // Trigger rebuild - reAuthCompleted is now true
              ref.read(reAuthCompletedProvider.notifier).setCompleted(true);
            },
          );
        }

        // Show role-specific home
        switch (user.role) {
          case UserRole.patient:
            return PatientHomeScreen(user: user);
          case UserRole.doctor:
            return DoctorHomeScreen(user: user);
          case UserRole.admin:
            return AdminHomeScreen(user: user);
        }
      },
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (err, _) => Scaffold(
        body: Center(child: Text('Error: $err')),
      ),
    );
  }
}
