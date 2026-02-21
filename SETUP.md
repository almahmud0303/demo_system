# Demo App Setup Guide

## Overview

This Flutter app supports **Android** and **Windows (Desktop)** with Firebase. It has 3 roles:

- **Patient**: Direct access after sign up
- **Doctor**: Requires admin approval + security passkey (a separate passkey from login password)
- **Admin**: Requires approval (for new admins) + security passkey (a separate passkey from login password)

---

## Step 1: Deploy Firestore Rules

1. Go to [Firebase Console](https://console.firebase.google.com) → your project (fir-9473e)
2. Open **Firestore Database** → **Rules** tab
3. Replace the rules with the content of `firestore.rules`
4. Click **Publish**

---

## Step 2: Create the First Admin

The first admin must be created manually because there is no one to approve them.

**Option A: Firebase Console**

1. Sign up a new account in the app (choose Admin role)
2. Go to **Firestore** → `users` collection
3. Find the document with the new user's UID
4. Set `approvalStatus` to `"approved"`
5. (Optional) Set `approvedBy` to the same UID
6. Sign in again — you'll be prompted to **set your security passkey** (different from login password). This is required for Doctor/Admin.

**Option B: Firebase CLI**

```bash
# After signing up as admin in the app, run:
firebase firestore:indexes  # Ensure you're in the project
# Then manually edit the document in Firestore Console as above
```

---

## Step 3: Run the App

### Android
```bash
cd demo
flutter run
# or
flutter run -d android
```

### Windows Desktop
```bash
cd demo
flutter run -d windows
```

---

## Architecture Summary

| File | Purpose |
|------|---------|
| `lib/models/user_model.dart` | UserRole, ApprovalStatus, AppUser model |
| `lib/services/auth_service.dart` | Firebase Auth + Firestore CRUD |
| `lib/providers/auth_provider.dart` | Riverpod providers for auth state |
| `lib/screens/auth_wrapper.dart` | Routes to correct screen based on auth/role |
| `lib/screens/auth/login_screen.dart` | Email/password login |
| `lib/screens/auth/register_screen.dart` | Sign up with role selection |
| `lib/screens/shared/reauth_screen.dart` | Extra protection: password re-entry for Doctor/Admin |
| `lib/screens/shared/pending_approval_screen.dart` | Shown when Doctor/Admin is pending |
| `lib/screens/patient/patient_home_screen.dart` | Patient dashboard |
| `lib/screens/doctor/doctor_home_screen.dart` | Doctor dashboard |
| `lib/screens/admin/admin_home_screen.dart` | Admin dashboard |
| `lib/screens/admin/pending_users_screen.dart` | Admin approves/rejects pending users |
