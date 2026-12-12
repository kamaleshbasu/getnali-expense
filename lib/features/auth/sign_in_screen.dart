import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:expenses/l10n/l10n.dart';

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
    // The keyboard's Done key and the button could both fire: one request only.
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
      _info = null;
    });
    try {
      await job();
    } on AuthException catch (e) {
      // A repeat tap can re-send a code that already signed us in.
      if (_signedInAs(_addr)) {
        _leave();
        return;
      }
      setState(() => _error = _authMessage(e));
    } on FunctionException catch (e) {
      final d = e.details;
      setState(() => _error = (d is Map ? d['error'] as String? : null) ?? context.l10n.errSendCode);
    } catch (_) {
      setState(() => _error = context.l10n.errGeneric);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  bool _signedInAs(String email) => _sb.auth.currentUser?.email?.toLowerCase() == email;

  /// Leaves the sign-in screen once a session exists, instead of waiting for
  /// the router to notice the auth event.
  void _leave() {
    if (!mounted || _sb.auth.currentUser == null) return;
    ref.read(localModeProvider.notifier).set(false);
    context.go('/dashboard');
  }

  String _authMessage(AuthException e) {
    final m = e.message.toLowerCase();
    if (m.contains('invalid login')) {
      return context.l10n.errBadLogin;
    }
    if (m.contains('expired') || m.contains('invalid') && m.contains('token')) {
      return context.l10n.errBadCode;
    }
    return e.message;
  }

  bool _checkEmail() {
    if (_emailRe.hasMatch(_addr)) return true;
    setState(() => _error = context.l10n.errInvalidEmail);
    return false;
  }

  Future<void> _signInWithPassword() async {
    if (!_checkEmail()) return;
    if (_password.text.isEmpty) {
      setState(() => _error = context.l10n.errEnterPassword);
      return;
    }
    await _run(() async {
      await _sb.auth.signInWithPassword(email: _addr, password: _password.text);
      _leave();
    });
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
        _info = context.l10n.codeSentTo(_addr);
      });
    });
  }

  Future<void> _verifyCode() async {
    final token = _code.text.trim();
    if (token.isEmpty) {
      setState(() => _error = context.l10n.errEnterCode);
      return;
    }
    if (_mode == _Mode.reset && _newPassword.text.length < 8) {
      setState(() => _error = context.l10n.errPasswordLength);
      return;
    }
    await _run(() async {
      if (_mode == _Mode.reset) {
        await _sb.auth.verifyOTP(email: _addr, token: token, type: OtpType.recovery);
        await _sb.auth.updateUser(UserAttributes(password: _newPassword.text));
      } else {
        await _sb.auth.verifyOTP(email: _addr, token: token, type: OtpType.email);
      }
      _leave();
    });
  }

  @override
  Widget build(BuildContext context) {
    final title = switch (_mode) {
      _Mode.password => context.l10n.signInTitle,
      _Mode.code => context.l10n.signInCodeTitle,
      _Mode.reset => context.l10n.resetTitle,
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
                TextSpan(
                  children: [
                    TextSpan(text: context.l10n.brandTagline1),
                    TextSpan(
                      text: context.l10n.brandTagline2,
                      style: Samipe.display(40).copyWith(fontWeight: FontWeight.w500, color: Samipe.green700),
                    ),
                  ],
                ),
                style: Samipe.display(40),
              ),
              const SizedBox(height: 28),
              Text(title, style: Samipe.display(24)),
              const SizedBox(height: 6),
              Text(switch (_mode) {
                _Mode.password => context.l10n.signInPasswordIntro,
                _Mode.code => context.l10n.signInCodeIntro,
                _Mode.reset => context.l10n.resetIntro,
              }, style: muted),
              const SizedBox(height: 20),
              TextField(
                controller: _email,
                enabled: !_codeSent,
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                autofillHints: const [AutofillHints.email, AutofillHints.username],
                decoration: InputDecoration(labelText: context.l10n.email),
                textInputAction: _mode == _Mode.password ? TextInputAction.next : TextInputAction.done,
                onSubmitted: (_) => _mode == _Mode.password ? null : _sendCode(),
              ),
              if (_mode == _Mode.password) ...[
                const SizedBox(height: 14),
                TextField(
                  controller: _password,
                  obscureText: _obscure,
                  autofillHints: const [AutofillHints.password],
                  decoration: InputDecoration(
                    labelText: context.l10n.password,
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
                  decoration: InputDecoration(labelText: context.l10n.codeFromEmail),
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
                      labelText: context.l10n.newPassword,
                      helperText: context.l10n.atLeast8,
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
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : Text(switch (_mode) {
                        _Mode.password => context.l10n.signInTitle,
                        _Mode.code => _codeSent ? context.l10n.continueLabel : context.l10n.emailMeCode,
                        _Mode.reset =>
                          _codeSent ? context.l10n.setNewPassword : context.l10n.emailMeResetCode,
                      }),
              ),
              const SizedBox(height: 4),
              if (_mode == _Mode.password) ...[
                TextButton(
                  onPressed: _busy ? null : () => _switch(_Mode.reset),
                  child: Text(context.l10n.forgotPassword),
                ),
                TextButton(
                  onPressed: _busy ? null : () => _switch(_Mode.code),
                  child: Text(context.l10n.useEmailedCode),
                ),
              ] else ...[
                if (_codeSent)
                  TextButton(onPressed: _busy ? null : _sendCode, child: Text(context.l10n.sendNewCode)),
                TextButton(
                  onPressed: _busy ? null : () => _switch(_Mode.password),
                  child: Text(context.l10n.usePasswordInstead),
                ),
              ],
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: _busy ? null : () => ref.read(localModeProvider.notifier).set(true),
                child: Text(context.l10n.continueWithoutAccount),
              ),
              const SizedBox(height: 8),
              Text(
                context.l10n.withoutAccountNote,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Samipe.muted, fontSize: 13),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
