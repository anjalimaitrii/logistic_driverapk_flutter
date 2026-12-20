import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:logistic_driverapk_flutter/services/auth_state.dart';
import 'package:logistic_driverapk_flutter/screens/login_screen.dart';
import 'package:logistic_driverapk_flutter/screens/home_screen.dart';
import 'package:logistic_driverapk_flutter/screens/change_password_screen.dart';
import 'package:logistic_driverapk_flutter/theme/app_colors.dart';
import 'package:logistic_driverapk_flutter/theme/app_text.dart';

void main() {
  runApp(const DriverApp());
}

class DriverApp extends StatelessWidget {
  const DriverApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Speedogistic Driver',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary, primary: AppColors.primary),
        scaffoldBackgroundColor: AppColors.slate50,
        textTheme: GoogleFonts.dmSansTextTheme(),
      ),
      home: const AuthWrapper(),
    );
  }
}

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  final AuthState _authState = AuthState();

  @override
  void initState() {
    super.initState();
    _authState.checkSavedAuth();
  }

  @override
  void dispose() {
    _authState.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _authState,
      builder: (context, _) {
        if (_authState.isLoading) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator(color: AppColors.primary)),
          );
        }
        if (_authState.startupFailed) return _OfflineStart(authState: _authState);
        if (!_authState.isAuthenticated) return LoginScreen(authState: _authState);
        if (_authState.mustChangePassword) return ChangePasswordScreen(authState: _authState);
        return HomeScreen(authState: _authState);
      },
    );
  }
}

/// Signed in, but the server could not be reached at start-up and there is no
/// saved profile to open with. The login is kept: retry, or sign out.
class _OfflineStart extends StatelessWidget {
  const _OfflineStart({required this.authState});

  final AuthState authState;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.cloud_off_rounded, color: AppColors.slate400, size: 44),
                const SizedBox(height: 16),
                Text("Can't reach the server", style: AppText.display(size: 18)),
                const SizedBox(height: 8),
                Text(
                  'Check your connection and try again. You are still signed in.',
                  textAlign: TextAlign.center,
                  style: AppText.body(size: 13, color: AppColors.slate500, height: 1.4),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
                    onPressed: authState.checkSavedAuth,
                    child: const Text('TRY AGAIN'),
                  ),
                ),
                TextButton(onPressed: authState.logout, child: const Text('Log out')),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
