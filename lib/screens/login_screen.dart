import 'package:flutter/material.dart';

import '../app_state.dart';
import '../theme.dart';
import '../widgets/top_bar.dart';

/// Same account as Skyport. "Håll mig inloggad" keeps the session, so the app opens straight
/// into the submit steps next time, also without a connection.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.state});

  final AppState state;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController(text: 'pilot@skyforest.se');
  final _password = TextEditingController(text: 'demo');
  bool _keepSignedIn = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Wordmark(size: 32),
                const SizedBox(height: 28),
                Panel(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(labelText: 'E-post'),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _password,
                        obscureText: true,
                        decoration: const InputDecoration(labelText: 'Lösenord'),
                        onSubmitted: (_) => _submit(),
                      ),
                      const SizedBox(height: 8),
                      CheckboxListTile(
                        value: _keepSignedIn,
                        onChanged: (v) => setState(() => _keepSignedIn = v ?? true),
                        title: const Text('Håll mig inloggad'),
                        controlAffinity: ListTileControlAffinity.leading,
                        contentPadding: EdgeInsets.zero,
                      ),
                      if (state.loginError != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(state.loginError!, style: const TextStyle(color: AppColors.dangerInk, fontWeight: FontWeight.w600)),
                        ),
                      FilledButton(
                        onPressed: state.loggingIn ? null : _submit,
                        child: Text(state.loggingIn ? 'Loggar in…' : 'Logga in'),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Samma konto som i Skyport. Första inloggningen kräver nät.',
                        style: TextStyle(color: AppColors.inkSoft),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _submit() => widget.state.login(_email.text, _password.text);
}
