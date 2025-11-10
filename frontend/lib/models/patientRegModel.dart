class Patient {
  final String name;
  final String email;
  final String password;
  final String phone;
  final String dateOfBirth;
  final String gender;
  final String address;

  Patient({
    required this.name,
    required this.email,
    required this.password,
    required this.phone,
    required this.dateOfBirth,
    required this.gender,
    required this.address,
  });

  Map<String, dynamic> toJson() => {
        "name": name,
        "email": email,
        "password": password,
        "phone": phone,
        "dateOfBirth": dateOfBirth,
        "gender": gender,
        "address": address,
      };
}
