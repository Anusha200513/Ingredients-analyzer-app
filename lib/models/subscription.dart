class Subscription {
  final String plan; // plan_id: 'free', 'pro_monthly', 'plus_monthly'
  final int scanUsage;
  final int? scanLimit; // null means unlimited
  final DateTime? expiresAt; // current_period_ends_at in database
  final bool isActive;

  const Subscription({
    required this.plan,
    required this.scanUsage,
    required this.scanLimit,
    this.expiresAt,
    required this.isActive,
  });

  factory Subscription.fromJson(Map<String, dynamic> json) {
    return Subscription(
      plan: json['plan_id'] ?? 'free',
      scanUsage: json['scan_usage'] ?? 0,
      scanLimit: json['scan_limit'],
      expiresAt: json['current_period_ends_at'] != null 
          ? DateTime.parse(json['current_period_ends_at']) 
          : null,
      isActive: json['status'] == 'active',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'plan_id': plan,
      'scan_usage': scanUsage,
      'status': isActive ? 'active' : 'inactive',
      'current_period_ends_at': expiresAt?.toIso8601String(),
    };
  }

  bool get isPremium => plan != 'free';
  bool get canScan => (isPremium || scanUsage < (scanLimit ?? 0)) && isActive;
  String get displayName => plan.toUpperCase();
} 