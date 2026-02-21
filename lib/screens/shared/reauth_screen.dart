import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/auth_service.dart';

/// Extra protection layer for Doctor and Admin.
/// Before they can access the app, they must enter their security passkey
/// (a separate passkey from the login password, set during registration).
class ReAuthScreen extends ConsumerStatefulWidget {
  final AppUser user;
  final VoidCallback onSuccess;

  const ReAuthScreen({
    super.key,
    required this.user,
    required this.onSuccess,
  });

  @override
  ConsumerState<ReAuthScreen> createState() => _ReAuthScreenState();
}

class _ReAuthScreenState extends ConsumerState<ReAuthScreen> {
  final _passkeyController = TextEditingController();
  bool _obscurePasskey = true;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _passkeyController.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    final passkey = _passkeyController.text;
    if (passkey.isEmpty) {
      setState(() => _errorMessage = 'Enter your security passkey');
      return;
    }
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final authService = ref.read(authServiceProvider);
      await authService.verifySecurityPasskey(passkey);
      ref.read(reAuthCompletedProvider.notifier).setCompleted(true);
      widget.onSuccess();
    } catch (e) {
      setState(() {
        _errorMessage = 'Incorrect security passkey. Please try again.';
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
                  Icons.security,
                  size: 64,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(height: 24),
                Text(
                  'Extra Security Verification',
                  style: Theme.of(context).textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'As a ${widget.user.role.name}, enter your security passkey to continue.\n'
                  '(This is different from your login password.)',
                  style: Theme.of(context).textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                TextField(
                  controller: _passkeyController,
                  obscureText: _obscurePasskey,
                  decoration: InputDecoration(
                    labelText: 'Security passkey',
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePasskey
                            ? Icons.visibility
                            : Icons.visibility_off,
                      ),
                      onPressed: () =>
                          setState(() => _obscurePasskey = !_obscurePasskey),
                    ),
                  ),
                  onSubmitted: (_) => _verify(),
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
                  onPressed: _isLoading ? null : _verify,
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Verify'),
                ),
                const SizedBox(height: 16),
                TextButton(
                  onPressed: () async {
                    await ref.read(authServiceProvider).signOut();
                    ref.read(reAuthCompletedProvider.notifier).setCompleted(false);
                    // AuthWrapper will rebuild and show LoginScreen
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
