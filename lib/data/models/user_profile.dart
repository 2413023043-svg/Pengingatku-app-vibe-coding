class UserProfile {
  const UserProfile({
    required this.id,
    this.email,
    this.displayName,
    this.defaultSnoozeMinutes = 10,
    required this.updatedAt,
  });

  final String id;
  final String? email;
  final String? displayName;
  final int defaultSnoozeMinutes;
  final DateTime updatedAt;

  factory UserProfile.fromSupabaseJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as String,
      email: json['email'] as String?,
      displayName: json['display_name'] as String?,
      defaultSnoozeMinutes: (json['default_snooze_minutes'] as int?) ?? 10,
      updatedAt: DateTime.parse(json['updated_at'] as String).toLocal(),
    );
  }
}
