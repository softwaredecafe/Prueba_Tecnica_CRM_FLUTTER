class User {
  final int? id;
  final String name;
  final String email;
  final String password; 
  final String? passwordSalt;
  final String phone;
  final String? avatar;
  final String? socialProvider; 
  final String? socialId;
  final DateTime createdAt;
  final DateTime updatedAt;

  User({
    this.id,
    required this.name,
    required this.email,
    required this.password,
    this.passwordSalt,
    required this.phone,
    this.avatar,
    this.socialProvider,
    this.socialId,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'password': password,
      'passwordSalt': passwordSalt,
      'phone': phone,
      'avatar': avatar,
      'socialProvider': socialProvider,
      'socialId': socialId,
      'createdAt': createdAt.millisecondsSinceEpoch,
      'updatedAt': updatedAt.millisecondsSinceEpoch,
    };
  }

  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      id: map['id'] as int?,
      name: map['name'] as String,
      email: map['email'] as String,
      password: map['password'] as String,
      passwordSalt: map['passwordSalt'] as String?,
      phone: map['phone'] as String,
      avatar: map['avatar'] as String?,
      socialProvider: map['socialProvider'] as String?,
      socialId: map['socialId'] as String?,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['createdAt'] as int),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updatedAt'] as int),
    );
  }

  User copyWith({
    int? id,
    String? name,
    String? email,
    String? password,
    String? passwordSalt,
    String? phone,
    String? avatar,
    String? socialProvider,
    String? socialId,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return User(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      password: password ?? this.password,
      passwordSalt: passwordSalt ?? this.passwordSalt,
      phone: phone ?? this.phone,
      avatar: avatar ?? this.avatar,
      socialProvider: socialProvider ?? this.socialProvider,
      socialId: socialId ?? this.socialId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  String toString() {
    return 'User(id: $id, name: $name, email: $email, phone: $phone, socialProvider: $socialProvider)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
  
    return other is User &&
        other.id == id &&
        other.name == name &&
        other.email == email &&
        other.password == password &&
        other.phone == phone &&
        other.avatar == avatar &&
        other.socialProvider == socialProvider &&
        other.socialId == socialId;
  }

  @override
  int get hashCode {
    return id.hashCode ^
        name.hashCode ^
        email.hashCode ^
        password.hashCode ^
        phone.hashCode ^
        avatar.hashCode ^
        socialProvider.hashCode ^
        socialId.hashCode;
  }
}