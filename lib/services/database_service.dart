import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/health_analysis.dart';
import '../models/subscription.dart';

class DatabaseService {
  // Singleton pattern
  DatabaseService._privateConstructor();
  static final DatabaseService instance = DatabaseService._privateConstructor();
  
  // Supabase client instance
  final SupabaseClient _client = Supabase.instance.client;
  
  // Table names
  static const String _tableName = 'analyses';
  static const String _subscriptionsTableName = 'subscriptions';
  static const String _profilesTableName = 'profiles';
  static const String _plansTableName = 'plans';
  
  /// Get the current user's ID
  String? get _currentUserId => _client.auth.currentUser?.id;
  String? get _currentUserEmail => _client.auth.currentUser?.email;
  
  /// Guard clause to ensure user is authenticated
  void _ensureAuthenticated() {
    if (_currentUserId == null) {
      throw StateError('User not authenticated. Please log in first.');
    }
  }
  
  /// Ensure user profile exists
  Future<void> _ensureProfile() async {
    try {
      final userId = _currentUserId!;
      final userEmail = _currentUserEmail;
      
      // Check if profile exists
      final profile = await _client
          .from(_profilesTableName)
          .select()
          .eq('id', userId)
          .maybeSingle();
      
      if (profile == null) {
        // Create profile if it doesn't exist
        await _client.from(_profilesTableName).insert({
          'id': userId,
          'email': userEmail,
        });
        print('Created profile for user: $userId');
      }
    } catch (e) {
      print('Error ensuring profile exists: $e');
      rethrow;
    }
  }
  
  /// Save a new analysis to the database
  Future<int> saveAnalysis(HealthAnalysis analysis) async {
    _ensureAuthenticated();
    
    try {
      final userId = _currentUserId!;
      print('Saving analysis for user: $userId');
      print('Product name: ${analysis.productIdentity.name}');
      
      // Ensure profile exists before saving analysis
      await _ensureProfile();
      
      // Convert the analysis object to a Map using toJson()
      final analysisJson = analysis.toJson();
      
      // Create the data structure for insertion
      final analysisData = {
        'user_id': userId,
        'analysis_data': analysisJson,
        'is_favorite': analysis.isFavorite,
      };
      
      print('Inserting analysis data into table: $_tableName');
      // Insert into the analyses table and get the ID
      final response = await _client.from(_tableName).insert(analysisData).select('id').single();
      final analysisId = response['id'] as int;
      
      print('Analysis saved to database with ID: $analysisId');
      print('Product: ${analysis.productIdentity.name}');
      return analysisId;
    } catch (e) {
      print('Error saving analysis to database: $e');
      print('Analysis product name: ${analysis.productIdentity.name}');
      rethrow;
    }
  }


  
  /// Get all analyses for the current user
  Future<List<HealthAnalysis>> getAnalyses() async {
    _ensureAuthenticated();
    
    try {
      // Get the current user's ID
      final userId = _currentUserId!;
      
      // Select all analyses for the current user, ordered by created_at descending
      final response = await _client
          .from(_tableName)
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false);
      
      // Convert the results back into a list of HealthAnalysis objects
      final analyses = <HealthAnalysis>[];
      for (final item in response) {
        try {
          final analysisData = item['analysis_data'] as Map<String, dynamic>;
          final analysis = HealthAnalysis.fromJson(analysisData);
          analyses.add(analysis);
        } catch (e) {
          print('Error parsing analysis data: $e');
          // Skip this item and continue with others
        }
      }
      
      return analyses;
    } catch (e) {
      print('Error getting analyses from database: $e');
      rethrow;
    }
  }
  
  /// Get analyses with their database IDs (for operations like delete/update)
  Future<List<Map<String, dynamic>>> getAnalysesWithIds() async {
    _ensureAuthenticated();
    
    try {
      // Get the current user's ID
      final userId = _currentUserId!;
      
      // Select all analyses for the current user, ordered by created_at descending
      final response = await _client
          .from(_tableName)
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false);
      
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error getting analyses with IDs from database: $e');
      rethrow;
    }
  }
  
  /// Delete a specific analysis by its database ID
  Future<void> deleteAnalysis(int id) async {
    _ensureAuthenticated();
    
    try {
      await _client
          .from(_tableName)
          .delete()
          .eq('id', id)
          .eq('user_id', _currentUserId!); // Ensure user can only delete their own data
      
      print('Analysis deleted from database: ID $id');
    } catch (e) {
      print('Error deleting analysis from database: $e');
      rethrow;
    }
  }
  
  /// Toggle the favorite status of an analysis
  Future<void> toggleFavorite(int id, bool currentStatus) async {
    _ensureAuthenticated();
    
    try {
      final newStatus = !currentStatus;
      
      await _client
          .from(_tableName)
          .update({'is_favorite': newStatus})
          .eq('id', id)
          .eq('user_id', _currentUserId!); // Ensure user can only update their own data
      
      print('Favorite status toggled for analysis ID $id: $newStatus');
    } catch (e) {
      print('Error toggling favorite status: $e');
      rethrow;
    }
  }

  /// Get the current user's subscription
  Future<Subscription> getCurrentUserSubscription() async {
    _ensureAuthenticated();
    
    try {
      final userId = _currentUserId!;
      
      // Try to get existing subscription with plan details
      final response = await _client
          .from(_subscriptionsTableName)
          .select('*, plans!inner(*)')
          .eq('user_id', userId)
          .single();
      
      if (response != null) {
        final plan = response['plans'];
        return Subscription(
          plan: response['plan_id'],
          scanUsage: response['scan_usage'] ?? 0,
          scanLimit: plan['scan_limit'],
          isActive: response['status'] == 'active',
          expiresAt: response['current_period_ends_at'] != null 
              ? DateTime.parse(response['current_period_ends_at']) 
              : null,
        );
      }
      
      throw StateError('No subscription found for user');
    } catch (e) {
      print('Error getting user subscription: $e');
      // Return default free subscription on error
      return const Subscription(
        plan: 'free',
        scanUsage: 0,
        scanLimit: 10,
        isActive: true,
      );
    }
  }

  /// Check if user can perform a scan based on their subscription
  Future<Map<String, dynamic>> checkScanEntitlement() async {
    _ensureAuthenticated();
    
    try {
      final userId = _currentUserId!;
      
      // Get user's subscription data with plan details
      final response = await _client
          .from(_subscriptionsTableName)
          .select('scan_usage, status, plans!inner(scan_limit)')
          .eq('user_id', userId)
          .single();
      
      final scanUsage = response['scan_usage'] as int;
      final isActive = response['status'] == 'active';
      final scanLimit = response['plans']['scan_limit'] as int?;
      
      // Determine if user can scan (must have active subscription and be within limits)
      final canScan = isActive && (scanLimit == null || scanUsage < scanLimit);
      
      return {
        'canScan': canScan,
        'usage': scanUsage,
        'limit': scanLimit,
      };
    } catch (e) {
      print('Error checking scan entitlement: $e');
      rethrow;
    }
  }

  /// Update scan usage for the current user
  Future<void> incrementScanUsage() async {
    _ensureAuthenticated();
    
    try {
      final userId = _currentUserId!;
      
      // Get current scan usage
      final response = await _client
          .from(_subscriptionsTableName)
          .select('scan_usage')
          .eq('user_id', userId)
          .single();
      
      final currentUsage = response['scan_usage'] as int? ?? 0;
      
      // Update scan usage with increment
      await _client
          .from(_subscriptionsTableName)
          .update({
            'scan_usage': currentUsage + 1,
          })
          .eq('user_id', userId);
      
      print('Scan usage incremented for user: $userId');
    } catch (e) {
      print('Error incrementing scan usage: $e');
      rethrow;
    }
  }

  /// Get all available subscription plans
  Future<List<Map<String, dynamic>>> getAvailablePlans() async {
    try {
      final response = await _client
          .from(_plansTableName)
          .select()
          .order('price', ascending: true);
      
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error getting available plans: $e');
      rethrow;
    }
  }

  /// Update user's subscription plan
  Future<void> updateUserPlan(String newPlanId) async {
    _ensureAuthenticated();
    
    try {
      final userId = _currentUserId!;
      
      // Update the user's subscription plan and reset scan usage
      await _client
          .from(_subscriptionsTableName)
          .update({
            'plan_id': newPlanId,
            'scan_usage': 0, // Reset usage when upgrading
            'status': 'active',
          })
          .eq('user_id', userId);
      
      print('User plan updated to: $newPlanId');
    } catch (e) {
      print('Error updating user plan: $e');
      rethrow;
    }
  }


}
