import 'package:supabase_flutter/supabase_flutter.dart';

/// Service class to handle all authentication-related operations
class AuthService {
  // Singleton instance
  static final AuthService instance = AuthService._internal();
  AuthService._internal();

  // Get the Supabase client instance
  final SupabaseClient _supabase = Supabase.instance.client;

  /// Stream of auth changes (sign in, sign out, etc.)
  Stream<AuthState> get authStateChanges => _supabase.auth.onAuthStateChange;

  /// Get the currently signed-in user
  User? get currentUser => _supabase.auth.currentUser;

  /// Sign up a new user with email and password
  Future<AuthResponse> signUp({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _supabase.auth.signUp(
        email: email,
        password: password,
      );

      if (response.user == null) {
        throw Exception('User registration failed: No user data received');
      }

      return response;
    } catch (error) {
      throw Exception('Failed to sign up: ${error.toString()}');
    }
  }

  /// Sign in an existing user with email and password
  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );

      if (response.user == null) {
        throw Exception('Login failed: No user data received');
      }

      return response;
    } catch (error) {
      throw Exception('Failed to sign in: ${error.toString()}');
    }
  }

  /// Sign out the current user
  Future<void> signOut() async {
    try {
      await _supabase.auth.signOut();
    } catch (error) {
      throw Exception('Failed to sign out: ${error.toString()}');
    }
  }

  /// Check if a user is currently signed in
  bool get isAuthenticated => currentUser != null;

  /// Get the current user's ID (if authenticated)
  String? get currentUserId => currentUser?.id;

  /// Get the current user's email (if authenticated)
  String? get currentUserEmail => currentUser?.email;

  /// Get the current session (if authenticated)
  Session? get currentSession => _supabase.auth.currentSession;

  /// Refresh the current session
  Future<Session?> refreshSession() async {
    try {
      final response = await _supabase.auth.refreshSession();
      return response.session;
    } catch (error) {
      throw Exception('Failed to refresh session: ${error.toString()}');
    }
  }
} 