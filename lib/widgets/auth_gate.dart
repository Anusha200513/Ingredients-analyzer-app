import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mobileapp/screens/home_screen.dart';
import 'package:mobileapp/screens/login_screen.dart';
import 'package:mobileapp/services/auth_service.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: AuthService.instance.authStateChanges,
      builder: (context, snapshot) {
        // Show a loading indicator while the initial auth state is being fetched
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        // Check if we have an authenticated session
        final session = snapshot.data?.session;
        
        // If we have a session and a user, show the main app
        if (session != null && AuthService.instance.currentUser != null) {
          return const HomeScreen();
        }

        // Otherwise, show the login screen
        return const LoginScreen();
      },
    );
  }
}

/// Extension on BuildContext to easily access the AuthGate's state
extension AuthGateContext on BuildContext {
  /// Returns true if the user is currently authenticated
  bool get isAuthenticated => AuthService.instance.isAuthenticated;

  /// Returns the current user's ID if authenticated, null otherwise
  String? get currentUserId => AuthService.instance.currentUserId;

  /// Returns the current user's email if authenticated, null otherwise
  String? get currentUserEmail => AuthService.instance.currentUserEmail;

  /// Signs out the current user
  Future<void> signOut() => AuthService.instance.signOut();
} 