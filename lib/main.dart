import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:mobileapp/screens/results_screen.dart';
import 'package:mobileapp/screens/history_screen.dart';
import 'package:mobileapp/screens/favorites_screen.dart';
import 'package:mobileapp/screens/subscription_screen.dart';
import 'package:mobileapp/theme/app_theme.dart';
import 'package:mobileapp/config/constants.dart';
import 'package:mobileapp/providers/analysis_provider.dart';
import 'package:mobileapp/services/api_service.dart';
import 'package:mobileapp/screens/login_screen.dart';
import 'package:mobileapp/screens/signup_screen.dart';
import 'package:mobileapp/widgets/auth_gate.dart';

Future<void> main() async {
  print("[main] App starting...");
  // Initialize Flutter bindings
  WidgetsFlutterBinding.ensureInitialized();
  print("[main] Bindings initialized.");
  
  // Initialize Supabase
  print("[main] Initializing Supabase...");
  await Supabase.initialize(
    url: 'https://ofkgiygcwotmjeuthfrt.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im9ma2dpeWdjd290bWpldXRoZnJ0Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTE1MzQxNzksImV4cCI6MjA2NzExMDE3OX0.CFSa4ytcSePiibfKkz36Qc8bDPU4YwojbteIPwSfFAM',
  );
  print("[main] Supabase initialized.");
  
  // Print configuration for debugging
  print('=== Ingredients Analyzer Mobile App ===');
  ApiConfig.printConfig();
  print('======================================');
  
  print('[main.dart] App is launching with API Mode: ${ApiConfig.currentMode}');
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (context) => AnalysisProvider(ApiService()),
        ),
      ],
      child: MaterialApp(
        title: 'Ingredients Analyzer',
        theme: AppTheme.lightTheme,
        themeMode: ThemeMode.light,
        home: const AuthGate(),
        routes: {
          '/login': (context) => const LoginScreen(),
          '/signup': (context) => const SignUpScreen(),
          '/results': (context) => const ResultsScreen(),
          '/history': (context) => const HistoryScreen(),
          '/favorites': (context) => const FavoritesScreen(),
          '/subscription': (context) => const SubscriptionScreen(),
        },
        debugShowCheckedModeBanner: false,
      ),
    );
  }
} 