import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme.dart';
import '../../providers.dart';
import '../../widgets/common.dart';

enum _Mode { password, code, reset }

final _emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

/// Sign in with a password, or with a code emailed by our own edge function
/// (which also creates the account on first use). Forgotten passwords are reset
/// with an emailed code. Or skip sign-in and keep everything on this device.
class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});
  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _code = TextEditingController();
  final _newPassword = TextEditingController();
  _Mode _mode = _Mode.password;
  bool _codeSent = false;
  bool _busy = false;
  bool _obscure = true;
  String? _error;
  String? _info;

  SupabaseClient get _sb => ref.read(supabaseProvider)!;
  String get _addr => _email.text.trim().toLowerCase();

  void _switch(_Mode m) => setState(() {
        _mode = m;
        _codeSent = false;
        _error = null;
        _info = null;
        _code.clear();
      });

  Future<void> _run(Future<void> Function() job) async {
    setState(() {
      _busy = true;
      _error = null;
      _info = null;
    });
    try {
      await job();
    } on AuthException catch (e) {
      setState(() => _error = _authMessage(e));
    } on FunctionException catch (e) {
      final d = e.details;
      setState(() => _error =
          (d is Map ? d['error'] as String? : null) ?? "Couldn't send the code. Try again.");
    } catch (_) {
      setState(() => _error = 'Something went wrong. Check your connection and try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _authMessage(AuthException e) {
    final m = e.message.toLowerCase();
    if (m.contains('invalid login')) {
      return "That email and password don't match. Try again, or use Forgot password.";
    }
    if (m.contains('expired') || m.contains('invalid') && m.contains('token')) {
      return 'That code is wrong or has expired. Ask for a new one.';
    }
    return e.message;
  }

  bool _checkEmail() {
    if (_emailRe.hasMatch(_addr)) return true;
    setState(() => _error = 'Enter a valid email address.');
    return false;
  }

  Future<void> _signInWithPassword() async {
    if (!_checkEmail()) return;
    if (_password.text.isEmpty) {
      setState(() => _error = 'Enter your password.');
      return;
    }
    await _run(() => _sb.auth.signInWithPassword(email: _addr, password: _password.text));
  }

  Future<void> _sendCode() async {
    if (!_checkEmail()) return;
    await _run(() async {
      await _sb.functions.invoke(
        _mode == _Mode.reset ? 'send-password-reset' : 'send-login-code',
        body: {'email': _addr},
      );
      setState(() {
        _codeSent = true;
        _info = 'We sent a code to $_addr.';
      });
    });
  }

  Future<void> _verifyCode() async {
    final token = _code.text.trim();
    if (token.isEmpty) {
      setState(() => _error = 'Enter the code from your email.');
      return;
    }
    if (_mode == _Mode.reset && _newPassword.text.length < 8) {
      setState(() => _error = 'Choose a password of at least 8 characters.');
      return;
    }
    await _run(() async {
      if (_mode == _Mode.reset) {
        await _sb.auth.verifyOTP(email: _addr, token: token, type: OtpType.recovery);
        await _sb.auth.updateUser(UserAttributes(password: _newPassword.text));
      } else {
        await _sb.auth.verifyOTP(email: _addr, token: token, type: OtpType.email);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final title = switch (_mode) {
      _Mode.password => 'Sign in',
      _Mode.code => 'Sign in or create an account',
      _Mode.reset => 'Reset your password',
    };
    final muted = Theme.of(context).textTheme.bodyLarge?.copyWith(color: Samipe.muted);

    return Scaffold(
      body: SafeArea(
        child: AutofillGroup(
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
                    style: Samipe.display(40)
                        .copyWith(fontWeight: FontWeight.w500, color: Samipe.green700),
                  ),
                ]),
                style: Samipe.display(40),
              ),
              const SizedBox(height: 28),
              Text(title, style: Samipe.display(24)),
              const SizedBox(height: 6),
              Text(
                switch (_mode) {
                  _Mode.password => 'Use the email and password for your account.',
                  _Mode.code => "We'll email you a 6-digit code. New here? This creates "
                      'your account. You can add a password later in Settings.',
                  _Mode.reset => "We'll email you a code. Enter it with your new password.",
                },
                style: muted,
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _email,
                enabled: !_codeSent,
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                autofillHints: const [AutofillHints.email, AutofillHints.username],
                decoration: const InputDecoration(labelText: 'Email'),
                textInputAction:
                    _mode == _Mode.password ? TextInputAction.next : TextInputAction.done,
                onSubmitted: (_) => _mode == _Mode.password ? null : _sendCode(),
              ),
              if (_mode == _Mode.password) ...[
                const SizedBox(height: 14),
                TextField(
                  controller: _password,
                  obscureText: _obscure,
                  autofillHints: const [AutofillHints.password],
                  decoration: InputDecoration(
                    labelText: 'Password',
                    suffixIcon: IconButton(
                      icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                  ),
                  onSubmitted: (_) => _signInWithPassword(),
                ),
              ],
              if (_codeSent) ...[
                const SizedBox(height: 14),
                TextField(
                  controller: _code,
                  keyboardType: TextInputType.number,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  decoration: const InputDecoration(labelText: 'Code from your email'),
                  style: Samipe.data(size: 20),
                  onSubmitted: (_) => _mode == _Mode.reset ? null : _verifyCode(),
                ),
                if (_mode == _Mode.reset) ...[
                  const SizedBox(height: 14),
                  TextField(
                    controller: _newPassword,
                    obscureText: _obscure,
                    autofillHints: const [AutofillHints.newPassword],
                    decoration: InputDecoration(
                      labelText: 'New password',
                      helperText: 'At least 8 characters.',
                      suffixIcon: IconButton(
                        icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                        onPressed: () => setState(() => _obscure = !_obscure),
                      ),
                    ),
                    onSubmitted: (_) => _verifyCode(),
                  ),
                ],
              ],
              if (_info != null) ...[
                const SizedBox(height: 10),
                Text(_info!, style: const TextStyle(color: Samipe.muted)),
              ],
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(_error!, style: const TextStyle(color: Samipe.red)),
              ],
              const SizedBox(height: 22),
              FilledButton(
                onPressed: _busy
                    ? null
                    : switch (_mode) {
                        _Mode.password => _signInWithPassword,
                        _ => _codeSent ? _verifyCode : _sendCode,
                      },
                child: _busy
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : Text(switch (_mode) {
                        _Mode.password => 'Sign in',
                        _Mode.code => _codeSent ? 'Continue' : 'Email me a code',
                        _Mode.reset => _codeSent ? 'Set new password' : 'Email me a reset code',
                      }),
              ),
              const SizedBox(height: 4),
              if (_mode == _Mode.password) ...[
                TextButton(
                  onPressed: _busy ? null : () => _switch(_Mode.reset),
                  child: const Text('Forgot password?'),
                ),
                TextButton(
                  onPressed: _busy ? null : () => _switch(_Mode.code),
                  child: const Text('New here, or no password? Get an emailed code'),
                ),
              ] else ...[
                if (_codeSent)
                  TextButton(
                    onPressed: _busy ? null : _sendCode,
                    child: const Text('Send a new code'),
                  ),
                TextButton(
                  onPressed: _busy ? null : () => _switch(_Mode.password),
                  child: const Text('Sign in with a password instead'),
                ),
              ],
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: _busy ? null : () => ref.read(localModeProvider.notifier).set(true),
                child: const Text('Continue without an account'),
              ),
              const SizedBox(height: 8),
              const Text(
                "Without an account, receipts stay on this phone only and you can't invite "
                'people. You can sign in later from Settings and keep everything.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Samipe.muted, fontSize: 13),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
