import 'package:flutter/material.dart';
import 'package:logistic_driverapk_flutter/services/auth_state.dart';
import 'package:logistic_driverapk_flutter/screens/login_screen.dart';
import 'package:logistic_driverapk_flutter/screens/home_screen.dart';
import 'package:logistic_driverapk_flutter/theme/app_colors.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FleetTrack Driver App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.orange,
        fontFamily: 'sans-serif',
        useMaterial3: true,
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
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _authState,
      builder: (context, child) {
        if (_authState.isLoading) {
          // Matches the Shift Log login palette — asphalt bg, teal spinner.
          return const Scaffold(
            backgroundColor: AppColors.asphalt,
            body: Center(
              child: CircularProgressIndicator(
                color: AppColors.teal,
              ),
            ),
          );
        }

        if (!_authState.isAuthenticated) {
          return LoginScreen(authState: _authState);
        }

        return HomeScreen(authState: _authState);
      },
    );
  }
}
