import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:logistic_driverapk_flutter/screens/login_screen.dart';
import 'package:logistic_driverapk_flutter/services/auth_state.dart';
import 'package:logistic_driverapk_flutter/theme/app_colors.dart';
import 'package:logistic_driverapk_flutter/theme/app_text.dart';

/// Why [password] (typed twice) can't be used, or null when it can. The server
/// also refuses the shared starting password and the current one.
String? newPasswordProblem(String password, String confirm) {
  if (password.length < 8) return 'Use at least 8 characters.';
  if (password != confirm) return "The two passwords don't match.";
  return null;
}

/// Shown after login while the driver is still on the shared starting
/// password: they set their own before seeing their job.
class ChangePasswordScreen extends StatefulWidget {
  final AuthState authState;

  const ChangePasswordScreen({super.key, required this.authState});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _current = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _saving = false;
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final askCurrent = !widget.authState.knowsCurrentPassword;
    if (askCurrent && _current.text.isEmpty) {
      setState(() => _error = 'Enter your current password.');
      return;
    }
    final problem = newPasswordProblem(_password.text, _confirm.text);
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    final error = await widget.authState.changePassword(
      current: askCurrent ? _current.text : null,
      newPassword: _password.text,
    );
    if (!mounted || error == null) return;
    setState(() {
      _saving = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final askCurrent = !widget.authState.knowsCurrentPassword;
    return Scaffold(
      backgroundColor: AppColors.navy,
      body: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    authBrand(),
                    Expanded(
                      child: Container(
                        padding: EdgeInsets.fromLTRB(24, 34, 24, 24 + MediaQuery.of(context).padding.bottom),
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text('Set your password', style: AppText.display(size: 24)),
                            const SizedBox(height: 6),
                            Text(
                              'You signed in with the starting password. Choose your own to continue.',
                              style: AppText.body(size: 14, color: const Color(0xFF9AA3B2), weight: FontWeight.w400, height: 1.4),
                            ),
                            const SizedBox(height: 28),
                            if (_error != null) ...[
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppColors.red50,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: AppColors.red100),
                                ),
                                child: Text(_error!, style: AppText.body(size: 12.5, color: AppColors.red600, weight: FontWeight.w600)),
                              ),
                              const SizedBox(height: 18),
                            ],
                            if (askCurrent) ...[
                              authLabel('Current password'),
                              _field(_current, 'Starting password', TextInputAction.next, isCurrent: true),
                              const SizedBox(height: 18),
                            ],
                            authLabel('New password'),
                            _field(_password, 'At least 8 characters', TextInputAction.next, toggle: true),
                            const SizedBox(height: 18),
                            authLabel('Type it again'),
                            _field(_confirm, 'Same password', TextInputAction.done, onDone: _save),
                            const SizedBox(height: 28),
                            SizedBox(
                              height: 54,
                              child: FilledButton(
                                onPressed: _saving ? null : _save,
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.navy,
                                  disabledBackgroundColor: AppColors.navy.withValues(alpha: 0.7),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                                child: _saving
                                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                    : Text('SAVE PASSWORD',
                                        style: GoogleFonts.barlowCondensed(
                                            fontSize: 17, fontWeight: FontWeight.w700, letterSpacing: 0.8, color: Colors.white)),
                              ),
                            ),
                            const Spacer(),
                            const SizedBox(height: 16),
                            TextButton(
                              onPressed: _saving ? null : widget.authState.logout,
                              child: Text('Log out', style: AppText.body(size: 13, color: const Color(0xFFA8B0BF))),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _field(TextEditingController c, String hint, TextInputAction action, {bool toggle = false, bool isCurrent = false, VoidCallback? onDone}) {
    return TextField(
      controller: c,
      enabled: !_saving,
      obscureText: _obscure,
      textInputAction: action,
      autofillHints: [isCurrent ? AutofillHints.password : AutofillHints.newPassword],
      onSubmitted: onDone == null ? null : (_) => onDone(),
      style: AppText.body(size: 15),
      decoration: authDecoration(hint).copyWith(
        suffixIcon: toggle
            ? IconButton(
                onPressed: () => setState(() => _obscure = !_obscure),
                icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                    color: const Color(0xFF9AA3B2), size: 20),
              )
            : null,
      ),
    );
  }
}
