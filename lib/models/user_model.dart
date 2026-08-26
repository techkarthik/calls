class UserModel {
  final String id;
  final String email;
  final String username;
  final String? passwordHash;
  final String role; // 'admin' or 'user'
  final DateTime createdAt;

  UserModel({
    required this.id,
    required this.email,
    required this.username,
    this.passwordHash,
    required this.role,
    required this.createdAt,
  });

  bool get isAdmin => role.toLowerCase() == 'admin';

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id']?.toString() ?? '',
      email: map['email']?.toString() ?? '',
      username: map['username']?.toString() ?? '',
      passwordHash: map['password_hash']?.toString(),
      role: map['role']?.toString() ?? 'user',
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap({bool includePassword = true}) {
    final map = <String, dynamic>{
      'id': id,
      'email': email,
      'username': username,
      'role': role,
      'created_at': createdAt.toIso8601String(),
    };
    if (includePassword && passwordHash != null) {
      map['password_hash'] = passwordHash;
    }
    return map;
  }

  UserModel copyWith({
    String? id,
    String? email,
    String? username,
    String? passwordHash,
    String? role,
    DateTime? createdAt,
  }) {
    return UserModel(
      id: id ?? this.id,
      email: email ?? this.email,
      username: username ?? this.username,
      passwordHash: passwordHash ?? this.passwordHash,
      role: role ?? this.role,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
