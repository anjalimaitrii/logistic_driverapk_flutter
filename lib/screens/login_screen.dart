import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:logistic_driverapk_flutter/services/auth_state.dart';
import 'package:logistic_driverapk_flutter/theme/app_colors.dart';

const _asphalt = AppColors.asphalt;
const _asphaltPanel = AppColors.asphaltPanel;
const _paper = AppColors.paper;
const _teal = AppColors.teal;
const _tealDeep = AppColors.tealDeep;
const _warn = AppColors.warn;

class LoginScreen extends StatefulWidget {
  final AuthState authState;

  const LoginScreen({super.key, required this.authState});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with TickerProviderStateMixin {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;
  String? _errorMessage;

  late final AnimationController _introController;
  late final Animation<double> _routeProgress;
  late final Animation<double> _fadeUp;
  late final AnimationController _dotController;
  late final AnimationController _pulseController;

  bool get _reduceMotion => MediaQuery.of(context).disableAnimations;

  @override
  void initState() {
    super.initState();
    _introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
    _routeProgress = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.0, 0.7, curve: Curves.easeOutCubic),
    );
    _fadeUp = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.25, 1.0, curve: Curves.easeOutCubic),
    );
    _dotController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _introController.dispose();
    _dotController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    _pulseController.forward(from: 0);

    if (email.isEmpty || password.isEmpty) {
      setState(() {
        _errorMessage = "Please enter email and password.";
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    bool success = await widget.authState.login(email, password);

    if (mounted) {
      setState(() {
        _isLoading = false;
      });
      if (!success) {
        setState(() {
          _errorMessage =
              widget.authState.loginError ?? "Invalid credentials.";
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _asphalt,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(26.0, 30.0, 26.0, 20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Centered brand block on top, form card below, status
                      // pill pinned to the bottom edge like a system footer.
                      _buildBrandBlock(),
                      const SizedBox(height: 28),
                      _buildHeadline(),
                      const SizedBox(height: 22),
                      _buildCard(),
                      const Spacer(),
                      const SizedBox(height: 22),
                      _buildStatusPill(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBrandBlock() {
    return FadeTransition(
      opacity: _fadeUp,
      child: SlideTransition(
        position: _fadeUp.drive(
          Tween<Offset>(begin: const Offset(0, 0.08), end: Offset.zero),
        ),
        child: Column(
          children: [
            // Paper chip keeps the dark logo strokes visible on the
            // asphalt background.
            Container(
              width: 76,
              height: 76,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _paper,
                borderRadius: BorderRadius.circular(20),
              ),
              child: SvgPicture.asset(
                'assets/images/logo-hd.svg',
                fit: BoxFit.contain,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'SPEEDOGISTIC',
              textAlign: TextAlign.center,
              style: GoogleFonts.bebasNeue(
                color: _paper,
                fontSize: 38,
                letterSpacing: 3.2,
                height: 1.0,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedBuilder(
                  animation: _dotController,
                  builder: (context, _) => Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color.lerp(_teal, _tealDeep, _dotController.value),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'SHIFT LOG · DRIVER ACCESS',
                  style: GoogleFonts.jetBrainsMono(
                    color: _teal,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 2.2,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            AnimatedBuilder(
              animation: _routeProgress,
              builder: (context, _) => CustomPaint(
                size: const Size(150, 10),
                painter: _RouteLinePainter(
                  progress: _reduceMotion ? 1.0 : _routeProgress.value,
                  color: _teal,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeadline() {
    return FadeTransition(
      opacity: _fadeUp,
      child: SlideTransition(
        position: _fadeUp.drive(
          Tween<Offset>(begin: const Offset(0, 0.08), end: Offset.zero),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'ON THE',
              style: GoogleFonts.bebasNeue(
                color: _paper,
                fontSize: 52,
                height: 0.95,
                letterSpacing: 1.0,
              ),
            ),
            Text(
              'ROAD.',
              style: GoogleFonts.bebasNeue(
                color: _teal,
                fontSize: 52,
                height: 0.95,
                letterSpacing: 1.0,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Sign in with your registered email to start your shift.',
              style: GoogleFonts.dmSans(
                color: _paper.withValues(alpha: 0.6),
                fontSize: 13.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCard() {
    return FadeTransition(
      opacity: _fadeUp,
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: _paper,
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: _teal.withValues(alpha: 0.12),
              blurRadius: 28,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFieldLabel('EMAIL'),
            const SizedBox(height: 6),
            _buildTextField(
              controller: _emailController,
              hint: 'you@example.com',
              obscure: false,
              keyboardType: TextInputType.emailAddress,
              autofillName: 'driver-login-email',
            ),
            const SizedBox(height: 16),
            _buildFieldLabel('PASSWORD'),
            const SizedBox(height: 6),
            _buildTextField(
              controller: _passwordController,
              hint: 'Enter password',
              obscure: _obscurePassword,
              keyboardType: TextInputType.text,
              autofillName: 'driver-login-password',
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePassword ? Icons.visibility_off : Icons.visibility,
                  color: _asphalt.withValues(alpha: 0.4),
                  size: 20,
                ),
                onPressed: () {
                  setState(() {
                    _obscurePassword = !_obscurePassword;
                  });
                },
              ),
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 10),
              Text(
                _errorMessage!,
                style: GoogleFonts.dmSans(
                  color: _warn,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 18),
            _buildLoginButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildFieldLabel(String text) {
    return Text(
      text,
      style: GoogleFonts.jetBrainsMono(
        fontSize: 10.5,
        fontWeight: FontWeight.w600,
        color: _asphalt.withValues(alpha: 0.55),
        letterSpacing: 1.4,
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required bool obscure,
    required TextInputType keyboardType,
    required String autofillName,
    Widget? suffixIcon,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboardType,
      autocorrect: false,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.dmSans(
          color: _asphalt.withValues(alpha: 0.28),
          fontSize: 14,
        ),
        filled: true,
        fillColor: Colors.white,
        suffixIcon: suffixIcon,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: _asphalt.withValues(alpha: 0.10)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _teal, width: 1.6),
        ),
      ),
      style: GoogleFonts.dmSans(fontSize: 14, color: _asphalt),
    );
  }

  Widget _buildLoginButton() {
    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, child) {
        final glow = Curves.easeOut.transform(
          1 - (_pulseController.value - 0.0).abs(),
        );
        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: _teal.withValues(alpha: 0.35 * glow * (1 - _pulseController.value)),
                blurRadius: 24 * _pulseController.value,
                spreadRadius: 2 * _pulseController.value,
              ),
            ],
          ),
          child: child,
        );
      },
      child: SizedBox(
        width: double.infinity,
        height: 52,
        child: ElevatedButton(
          onPressed: _isLoading ? null : _handleLogin,
          style: ElevatedButton.styleFrom(
            backgroundColor: _teal,
            disabledBackgroundColor: _teal.withValues(alpha: 0.6),
            foregroundColor: _asphalt,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: _isLoading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    color: _asphalt,
                    strokeWidth: 2.4,
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'START SHIFT',
                      style: GoogleFonts.dmSans(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(Icons.arrow_forward_rounded, size: 18),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildStatusPill() {
    return FadeTransition(
      opacity: _fadeUp,
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: _asphaltPanel,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: _teal.withValues(alpha: 0.18)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedBuilder(
                animation: _dotController,
                builder: (context, _) => Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _teal.withValues(
                      alpha: 0.4 + (0.6 * _dotController.value),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Fleet systems online',
                style: GoogleFonts.jetBrainsMono(
                  color: _paper.withValues(alpha: 0.55),
                  fontSize: 10.5,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Draws a route line that plots itself left-to-right, with a small
// "current position" dot riding the leading edge while it draws.
class _RouteLinePainter extends CustomPainter {
  final double progress;
  final Color color;

  _RouteLinePainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2;
    final endX = size.width * progress;

    final linePaint = Paint()
      ..shader = LinearGradient(
        colors: [color.withValues(alpha: 0.0), color],
      ).createShader(Rect.fromLTWH(0, 0, endX, size.height))
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(Offset(0, y), Offset(endX, y), linePaint);

    if (progress > 0.02 && progress < 1.0) {
      canvas.drawCircle(Offset(endX, y), 3.5, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(covariant _RouteLinePainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}
