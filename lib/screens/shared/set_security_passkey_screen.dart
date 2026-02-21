import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/auth_service.dart';

/// Shown when Doctor/Admin has no security passkey set (e.g. first admin, migrated users).
/// Lets them create their security passkey (different from login password).
class SetSecurityPasskeyScreen extends ConsumerStatefulWidget {
  final AppUser user;
  final VoidCallback onSuccess;

  const SetSecurityPasskeyScreen({
    super.key,
    required this.user,
    required this.onSuccess,
  });

  @override
  ConsumerState<SetSecurityPasskeyScreen> createState() =>
      _SetSecurityPasskeyScreenState();
}

class _SetSecurityPasskeyScreenState extends ConsumerState<SetSecurityPasskeyScreen> {
  final _passkeyController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _obscurePasskey = true;
  bool _obscureConfirm = true;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _passkeyController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final passkey = _passkeyController.text;
    if (passkey.isEmpty) {
      setState(() => _errorMessage = 'Enter your security passkey');
      return;
    }
    if (passkey != _confirmController.text) {
      setState(() => _errorMessage = 'Passkeys do not match');
      return;
    }
    if (passkey.length < 4) {
      setState(() => _errorMessage = 'Passkey must be at least 4 characters');
      return;
    }
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      await ref.read(authServiceProvider).setSecurityPasskey(passkey);
      ref.read(reAuthCompletedProvider.notifier).setCompleted(true);
      widget.onSuccess();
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
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.lock_reset,
                  size: 64,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(height: 24),
                Text(
                  'Set Up Security Passkey',
                  style: Theme.of(context).textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'As a ${widget.user.role.name}, you need a security passkey.\n'
                  'This is different from your login password.',
                  style: Theme.of(context).textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                TextField(
                  controller: _passkeyController,
                  obscureText: _obscurePasskey,
                  decoration: InputDecoration(
                    labelText: 'Security passkey (min 4 characters)',
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePasskey ? Icons.visibility : Icons.visibility_off,
                      ),
                      onPressed: () =>
                          setState(() => _obscurePasskey = !_obscurePasskey),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _confirmController,
                  obscureText: _obscureConfirm,
                  decoration: InputDecoration(
                    labelText: 'Confirm security passkey',
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureConfirm
                            ? Icons.visibility
                            : Icons.visibility_off,
                      ),
                      onPressed: () =>
                          setState(() => _obscureConfirm = !_obscureConfirm),
                    ),
                  ),
                ),
                if (_errorMessage != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    _errorMessage!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _isLoading ? null : _save,
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Save Security Passkey'),
                ),
                const SizedBox(height: 16),
                TextButton(
                  onPressed: () async {
                    await ref.read(authServiceProvider).signOut();
                    ref.read(reAuthCompletedProvider.notifier).setCompleted(false);
                  },
                  child: const Text('Sign out instead'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
