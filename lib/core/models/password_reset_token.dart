class PasswordResetToken {
  final int? id;
  final String email;
  final String token;
  final DateTime createdAt;
  final DateTime expiresAt;
  final bool used;

  PasswordResetToken({
    this.id,
    required this.email,
    required this.token,
    DateTime? createdAt,
    required this.expiresAt,
    this.used = false,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'email': email,
      'token': token,
      'createdAt': createdAt.millisecondsSinceEpoch,
      'expiresAt': expiresAt.millisecondsSinceEpoch,
      'used': used ? 1 : 0,
    };
  }

  factory PasswordResetToken.fromMap(Map<String, dynamic> map) {
    return PasswordResetToken(
      id: map['id'],
      email: map['email'],
      token: map['token'],
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['createdAt']),
      expiresAt: DateTime.fromMillisecondsSinceEpoch(map['expiresAt']),
      used: map['used'] == 1,
    );
  }

  bool get isValid => !used && expiresAt.isAfter(DateTime.now());

  PasswordResetToken copyWith({
    int? id,
    String? email,
    String? token,
    DateTime? createdAt,
    DateTime? expiresAt,
    bool? used,
  }) {
    return PasswordResetToken(
      id: id ?? this.id,
      email: email ?? this.email,
      token: token ?? this.token,
      createdAt: createdAt ?? this.createdAt,
      expiresAt: expiresAt ?? this.expiresAt,
      used: used ?? this.used,
    );
  }
}