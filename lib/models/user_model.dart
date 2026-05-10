/// Modèle utilisateur pour l'application mobile
/// Représente les informations de l'utilisateur authentifié

class UserModel {
  final String id;
  final String email;
  final String firstName;
  final String lastName;
  final String role;
  final String bio;
  final String? walletAddress;
  final int pctBalance;

  UserModel({
    required this.id,
    required this.email,
    required this.firstName,
    required this.lastName,
    required this.role,
    required this.bio,
    this.walletAddress,
    this.pctBalance = 0,
  });

  /// Créer une instance UserModel à partir d'une réponse JSON
  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: (json['id'] ?? json['_id']) as String,
      email: json['email'] as String,
      firstName: json['firstName'] as String,
      lastName: json['lastName'] as String,
      role: json['role'] as String,
      bio: json['bio'] as String? ?? '',
      walletAddress: json['walletAddress'] as String?,
      pctBalance: (json['pctBalance'] as num?)?.toInt() ?? 0,
    );
  }

  /// Convertir en JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'firstName': firstName,
      'lastName': lastName,
      'role': role,
      'bio': bio,
      'walletAddress': walletAddress,
      'pctBalance': pctBalance,
    };
  }

  /// Nom complet
  String get fullName => '$firstName $lastName';

  /// Copier avec modifications
  UserModel copyWith({
    String? id,
    String? email,
    String? firstName,
    String? lastName,
    String? role,
    String? bio,
    String? walletAddress,
    int? pctBalance,
  }) {
    return UserModel(
      id: id ?? this.id,
      email: email ?? this.email,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      role: role ?? this.role,
      bio: bio ?? this.bio,
      walletAddress: walletAddress ?? this.walletAddress,
      pctBalance: pctBalance ?? this.pctBalance,
    );
  }

  @override
  String toString() =>
      'UserModel(id: $id, email: $email, firstName: $firstName, lastName: $lastName, role: $role)';
}
