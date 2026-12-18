
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../service/auth_service.dart';
import '../Home_Screen/home_screen.dart';
import 'login_screen.dart';

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    final AuthService authService = AuthService();

    return StreamBuilder<User?>(
      stream: authService.authStateChanges,
      builder: (context, snapshot) {
        // Loading State
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: Color(0xFF0A0C10),
            body: Center(
              child: CircularProgressIndicator(
                color: Color(0xFF52FB17),
              ),
            ),
          );
        }

        // User Logged In
        if (snapshot.hasData) {
          return const HomeScreen();
        }

        // User Not Logged In
        return const LoginScreen();
      },
    );
  }
}
