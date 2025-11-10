class UserModel {
  final int id;
  final String name;
  final String email;
  final String role;
  final String? phone;
  final String? token;

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.phone,
    this.token,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['user']['id'] ?? 0,
      name: json['user']['name'] ?? '',
      email: json['user']['email'] ?? '',
      role: json['user']['role'] ?? '',
      phone: json['user']['phone'],
      token: json['token'],
    );
  }
}
