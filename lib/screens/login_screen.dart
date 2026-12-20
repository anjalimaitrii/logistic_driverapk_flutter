import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:logistic_driverapk_flutter/services/auth_state.dart';
import 'package:logistic_driverapk_flutter/theme/app_colors.dart';
import 'package:logistic_driverapk_flutter/theme/app_text.dart';

// Same look as the web panel's login on a phone: navy brand panel, white sheet.
const _fieldFill = Color(0xFFF4F6FB);
const _fieldBorder = Color(0xFFDDE1EB);
const _labelColor = Color(0xFF4A5568);
const _mutedColor = Color(0xFF9AA3B2);

class LoginScreen extends StatefulWidget {
  final AuthState authState;

  const LoginScreen({super.key, required this.authState});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    // Why the app came back here, e.g. "Your session has ended. Please log in again."
    _errorMessage = widget.authState.loginError;
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (_isLoading) return;
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (email.isEmpty || password.isEmpty) {
      setState(() => _errorMessage = 'Please enter email and password.');
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    final success = await widget.authState.login(email, password);
    if (!mounted || success) return;
    setState(() {
      _isLoading = false;
      _errorMessage = widget.authState.loginError ?? 'Invalid credentials.';
    });
  }

  @override
  Widget build(BuildContext context) {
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
                    Expanded(child: _sheet(context)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _sheet(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(24, 34, 24, 24 + MediaQuery.of(context).padding.bottom),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Welcome back', style: AppText.display(size: 24)),
            const SizedBox(height: 6),
            Text('Sign in to see your job.', style: AppText.body(size: 14, color: _mutedColor, weight: FontWeight.w400)),
            const SizedBox(height: 28),
            if (_errorMessage != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.red50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.red100),
                ),
                child: Text(_errorMessage!, style: AppText.body(size: 12.5, color: AppColors.red600, weight: FontWeight.w600)),
              ),
              const SizedBox(height: 18),
            ],
            authLabel('Email'),
            TextField(
              controller: _emailController,
              enabled: !_isLoading,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email, AutofillHints.username],
              autocorrect: false,
              style: AppText.body(size: 15),
              decoration: authDecoration('e.g. driver@example.com'),
            ),
            const SizedBox(height: 18),
            authLabel('Password'),
            TextField(
              controller: _passwordController,
              enabled: !_isLoading,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              onSubmitted: (_) => _handleLogin(),
              style: AppText.body(size: 15),
              decoration: authDecoration('••••••••').copyWith(
                suffixIcon: IconButton(
                  onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                  icon: Icon(_obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                      color: _mutedColor, size: 20),
                ),
              ),
            ),
            const SizedBox(height: 28),
            SizedBox(
              height: 54,
              child: FilledButton(
                onPressed: _isLoading ? null : _handleLogin,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.navy,
                  disabledBackgroundColor: AppColors.navy.withValues(alpha: 0.7),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: _isLoading
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : Text('SIGN IN',
                        style: GoogleFonts.barlowCondensed(
                            fontSize: 17, fontWeight: FontWeight.w700, letterSpacing: 0.8, color: Colors.white)),
              ),
            ),
            const Spacer(),
            const SizedBox(height: 24),
            Text(
              'Trouble signing in? Contact your fleet team.',
              textAlign: TextAlign.center,
              style: AppText.body(size: 13, color: const Color(0xFFA8B0BF), weight: FontWeight.w400),
            ),
          ],
        ),
      ),
    );
  }
}

/// The navy brand header of the sign-in screens.
Widget authBrand() {
  return Padding(
    padding: const EdgeInsets.fromLTRB(26, 34, 26, 34),
    child: Row(
      children: [
        Container(
          width: 48,
          height: 48,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
          child: SvgPicture.asset('assets/images/logo-hd.svg'),
        ),
        const SizedBox(width: 14),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Speedogistic',
                style: GoogleFonts.barlowCondensed(fontSize: 26, fontWeight: FontWeight.w800, color: Colors.white, height: 1)),
            const SizedBox(height: 4),
            Text('DRIVER APP', style: AppText.label(size: 10, color: Colors.white38, spacing: 2)),
          ],
        ),
      ],
    ),
  );
}

/// A field label on the sign-in screens.
Widget authLabel(String text) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(text, style: AppText.body(size: 12, weight: FontWeight.w600, color: _labelColor)),
    );

/// A text field's look on the sign-in screens.
InputDecoration authDecoration(String hint) {
  OutlineInputBorder outline(Color c) =>
      OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: c, width: 1.5));
  return InputDecoration(
    hintText: hint,
    hintStyle: AppText.body(size: 15, color: const Color(0xFFC2C9D6), weight: FontWeight.w400),
    filled: true,
    fillColor: _fieldFill,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
    enabledBorder: outline(_fieldBorder),
    disabledBorder: outline(_fieldBorder),
    focusedBorder: outline(AppColors.primary),
  );
}
