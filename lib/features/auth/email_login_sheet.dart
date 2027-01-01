import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rbc_flutter_professional/core/theme/app_colors.dart';
import 'package:rbc_flutter_professional/features/auth/auth_controller.dart';
import 'package:rbc_flutter_professional/features/cast/screen_cast.dart';

enum _Mode { login, signUp, reset }

/// ওয়েবের মতো ই-মেইল ও পাসওয়ার্ড দিয়ে লগইন, নতুন অ্যাকাউন্ট ও পাসওয়ার্ড পুনরুদ্ধার। সফল হলে true।
class EmailLoginSheet extends StatefulWidget {
  const EmailLoginSheet({super.key});

  static Future<bool> show(BuildContext context) async =>
      await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: RbcColors.surface,
        builder: (_) => const TvPrivate(compact: true, child: EmailLoginSheet()),
      ) ??
      false;

  @override
  State<EmailLoginSheet> createState() => _EmailLoginSheetState();
}

class _EmailLoginSheetState extends State<EmailLoginSheet> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  _Mode _mode = _Mode.login;
  bool _hidden = true;
  bool _busy = false;
  String? _message;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _to(_Mode mode) => setState(() {
        _mode = mode;
        _message = null;
      });

  Future<void> _submit() async {
    final auth = context.read<AuthController>();
    final email = _email.text.trim();
    if (email.isEmpty) return setState(() => _message = 'ই-মেইল ঠিকানা লিখুন');
    if (_mode == _Mode.signUp && _name.text.trim().isEmpty) return setState(() => _message = 'আপনার নাম লিখুন');
    if (_mode != _Mode.reset && _password.text.length < 6) {
      return setState(() => _message = 'পাসওয়ার্ড কমপক্ষে ৬ অক্ষরের হতে হবে');
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    if (_mode == _Mode.reset) {
      final error = await auth.resetPassword(email);
      if (!mounted) return;
      return setState(() {
        _busy = false;
        _message = error ?? '$email ঠিকানায় পাসওয়ার্ড বদলানোর লিংক পাঠানো হয়েছে। স্প্যাম ফোল্ডারও দেখুন।';
      });
    }
    final ok = _mode == _Mode.login
        ? await auth.loginWithEmail(email, _password.text)
        : await auth.signUp(_name.text.trim(), email, _password.text);
    if (!mounted) return;
    if (ok) return Navigator.pop(context, true);
    setState(() {
      _busy = false;
      _message = auth.error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final (title, action) = switch (_mode) {
      _Mode.login => ('ই-মেইল দিয়ে লগইন', 'লগইন করুন'),
      _Mode.signUp => ('নতুন অ্যাকাউন্ট', 'অ্যাকাউন্ট তৈরি করুন'),
      _Mode.reset => ('পাসওয়ার্ড পুনরুদ্ধার', 'লিংক পাঠান'),
    };
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(22, 22, 22, 22 + MediaQuery.viewInsetsOf(context).bottom),
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: RbcColors.primary)),
            const SizedBox(height: 18),
            if (_mode == _Mode.signUp) ...[
              TextField(controller: _name, autofillHints: const [AutofillHints.name], decoration: const InputDecoration(labelText: 'পূর্ণ নাম')),
              const SizedBox(height: 12),
            ],
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(labelText: 'ই-মেইল ঠিকানা'),
            ),
            if (_mode != _Mode.reset) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _password,
                obscureText: _hidden,
                autofillHints: [_mode == _Mode.login ? AutofillHints.password : AutofillHints.newPassword],
                onSubmitted: (_) => _busy ? null : _submit(),
                decoration: InputDecoration(
                  labelText: 'পাসওয়ার্ড',
                  suffixIcon: IconButton(
                    tooltip: _hidden ? 'দেখুন' : 'লুকান',
                    icon: Icon(_hidden ? Icons.visibility_rounded : Icons.visibility_off_rounded),
                    onPressed: () => setState(() => _hidden = !_hidden),
                  ),
                ),
              ),
            ],
            if (_message?.isNotEmpty ?? false) ...[
              const SizedBox(height: 12),
              Text(_message!, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700, color: RbcColors.primary)),
            ],
            const SizedBox(height: 16),
            FilledButton(onPressed: _busy ? null : _submit, child: Text(_busy ? 'অপেক্ষা করুন...' : action)),
            const SizedBox(height: 6),
            Wrap(
              alignment: WrapAlignment.center,
              children: [
                if (_mode != _Mode.login) TextButton(onPressed: _busy ? null : () => _to(_Mode.login), child: const Text('লগইনে ফিরুন')),
                if (_mode == _Mode.login) ...[
                  TextButton(onPressed: _busy ? null : () => _to(_Mode.signUp), child: const Text('নতুন অ্যাকাউন্ট খুলুন')),
                  TextButton(onPressed: _busy ? null : () => _to(_Mode.reset), child: const Text('পাসওয়ার্ড ভুলে গেছেন?')),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
