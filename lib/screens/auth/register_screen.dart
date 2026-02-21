import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/auth_service.dart';
import 'role_selection_screen.dart';

/// Register screen: email, password, display name, and role selection.
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _displayNameController = TextEditingController();
  final _securityPasskeyController = TextEditingController();
  final _securityPasskeyConfirmController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureSecurityPasskey = true;
  bool _obscureSecurityPasskeyConfirm = true;
  bool _isLoading = false;
  String? _errorMessage;
  UserRole? _selectedRole;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _displayNameController.dispose();
    _securityPasskeyController.dispose();
    _securityPasskeyConfirmController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (_selectedRole == null) {
      setState(() => _errorMessage = 'Please select a role');
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    // Doctor and Admin must set a security passkey (different from login password).
    String? securityPasskey;
    if (_selectedRole == UserRole.doctor || _selectedRole == UserRole.admin) {
      securityPasskey = _securityPasskeyController.text;
      if (securityPasskey.isEmpty) {
        setState(() => _errorMessage = 'Enter your security passkey');
        return;
      }
      if (securityPasskey != _securityPasskeyConfirmController.text) {
        setState(() => _errorMessage = 'Security passkeys do not match');
        return;
      }
      if (securityPasskey.length < 4) {
        setState(() => _errorMessage = 'Security passkey must be at least 4 characters');
        return;
      }
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final authService = ref.read(authServiceProvider);
      await authService.signUp(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        displayName: _displayNameController.text.trim(),
        role: _selectedRole!,
        securityPasskey: securityPasskey,
      );
      if (mounted) {
        ref.read(reAuthCompletedProvider.notifier).setCompleted(false);
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } on FirebaseAuthException catch (e) {
      setState(() {
        _errorMessage = e.message ?? 'Registration failed';
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Register')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _displayNameController,
                  decoration: const InputDecoration(
                    labelText: 'Display Name',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) =>
                      v == null || v.isEmpty ? 'Enter name' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) =>
                      v == null || v.isEmpty ? 'Enter email' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  decoration: InputDecoration(
                    labelText: 'Password (min 6 characters)',
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility
                            : Icons.visibility_off,
                      ),
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                    ),
                  ),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Enter password';
                    if (v.length < 6) return 'Password must be at least 6 characters';
                    return null;
                  },
                ),
                const SizedBox(height: 24),
                const Text('Select your role:'),
                const SizedBox(height: 8),
                RoleSelectionWidget(
                  selectedRole: _selectedRole,
                  onRoleSelected: (role) =>
                      setState(() => _selectedRole = role),
                ),
                if (_selectedRole == UserRole.doctor ||
                    _selectedRole == UserRole.admin) ...[
                  const SizedBox(height: 24),
                  const Divider(),
                  const SizedBox(height: 16),
                  Text(
                    'Security Passkey (required for ${_selectedRole!.name})',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'This is a separate passkey from your login password. '
                    'You will need it each time you sign in.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _securityPasskeyController,
                    obscureText: _obscureSecurityPasskey,
                    decoration: InputDecoration(
                      labelText: 'Security passkey (min 4 characters)',
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscureSecurityPasskey
                              ? Icons.visibility
                              : Icons.visibility_off,
                        ),
                        onPressed: () => setState(
                            () => _obscureSecurityPasskey = !_obscureSecurityPasskey),
                      ),
                    ),
                    validator: (v) {
                      if (_selectedRole != UserRole.doctor &&
                          _selectedRole != UserRole.admin) return null;
                      if (v == null || v.isEmpty) return 'Enter security passkey';
                      if (v.length < 4) return 'Min 4 characters';
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _securityPasskeyConfirmController,
                    obscureText: _obscureSecurityPasskeyConfirm,
                    decoration: InputDecoration(
                      labelText: 'Confirm security passkey',
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscureSecurityPasskeyConfirm
                              ? Icons.visibility
                              : Icons.visibility_off,
                        ),
                        onPressed: () => setState(() =>
                            _obscureSecurityPasskeyConfirm =
                                !_obscureSecurityPasskeyConfirm),
                      ),
                    ),
                    validator: (v) {
                      if (_selectedRole != UserRole.doctor &&
                          _selectedRole != UserRole.admin) return null;
                      if (v != _securityPasskeyController.text) {
                        return 'Passkeys do not match';
                      }
                      return null;
                    },
                  ),
                ],
                if (_errorMessage != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    _errorMessage!,
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ],
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _isLoading ? null : _register,
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Register'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
