import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme.dart';
import '../../providers.dart';
import '../../widgets/common.dart';

/// Email one-time code sign-in. No passwords to manage.
class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});
  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _email = TextEditingController();
  final _code = TextEditingController();
  bool _codeSent = false;
  bool _busy = false;
  String? _error;

  SupabaseClient get _sb => ref.read(supabaseProvider)!;

  Future<void> _sendCode() async {
    final email = _email.text.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      setState(() => _error = 'Enter a valid email address.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      // Our edge function mints the code and emails it via Resend, so sign-in
      // isn't capped by Supabase's built-in mailer.
      await _sb.functions.invoke('send-login-code', body: {'email': email});
      setState(() => _codeSent = true);
    } on FunctionException catch (e) {
      final d = e.details;
      setState(() => _error = (d is Map ? d['error'] as String? : null) ??
          "Couldn't send the code. Try again.");
    } catch (_) {
      setState(() => _error = "Couldn't send the code. Check your connection and try again.");
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verify() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _sb.auth.verifyOTP(
        email: _email.text.trim(),
        token: _code.text.trim(),
        type: OtpType.email,
      );
    } on AuthException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 48, 24, 24),
          children: [
            const Eyebrow('nali expenses', accent: true),
            const SizedBox(height: 16),
            Text.rich(
              TextSpan(children: [
                const TextSpan(text: 'Every receipt, '),
                TextSpan(
                  text: 'counted.',
                  style: Samipe.display(40).copyWith(
                    fontWeight: FontWeight.w500,
                    color: Samipe.green700,
                  ),
                ),
              ]),
              style: Samipe.display(40),
            ),
            const SizedBox(height: 12),
            Text(
              'Snap a receipt and the items, tax and total are read for you. '
              'Sign in with your email to start.',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Samipe.muted),
            ),
            const SizedBox(height: 32),
            TextField(
              controller: _email,
              enabled: !_codeSent,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(labelText: 'Email'),
              onSubmitted: (_) => _sendCode(),
            ),
            if (_codeSent) ...[
              const SizedBox(height: 16),
              TextField(
                controller: _code,
                keyboardType: TextInputType.number,
                autofillHints: const [AutofillHints.oneTimeCode],
                decoration: const InputDecoration(labelText: 'Code from your email'),
                style: Samipe.data(size: 20),
                onSubmitted: (_) => _verify(),
              ),
              const SizedBox(height: 8),
              Text('We sent a code to ${_email.text.trim()}.',
                  style: const TextStyle(color: Samipe.muted)),
            ],
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: const TextStyle(color: Samipe.red)),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _busy ? null : (_codeSent ? _verify : _sendCode),
              child: _busy
                  ? const SizedBox(
                      width: 20, height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : Text(_codeSent ? 'Sign in' : 'Email me a code'),
            ),
            if (_codeSent)
              TextButton(
                onPressed: _busy ? null : () => setState(() {
                  _codeSent = false;
                  _code.clear();
                }),
                child: const Text('Use a different email'),
              ),
            if (!_codeSent) ...[
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: _busy ? null : () => ref.read(localModeProvider.notifier).set(true),
                child: const Text('Continue without an account'),
              ),
              const SizedBox(height: 8),
              const Text(
                'Without an account, receipts stay on this phone only and you can\'t invite '
                'people. You can sign in later from Settings and keep everything.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Samipe.muted, fontSize: 13),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
