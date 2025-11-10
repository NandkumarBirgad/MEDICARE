class Doctor {
  final String name;
  final String email;
  final String password;
  final String phone;
  final String licenseNumber;
  final String specialization;
  final String qualification;
  final int experience;
  final String address;
  final double latitude;        // <-- NEW FIELD
  final double longitude;
  final int maxDistanceKm;

  Doctor({
    required this.name,
    required this.email,
    required this.password,
    required this.phone,
    required this.licenseNumber,
    required this.specialization,
    required this.qualification,
    required this.experience,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.maxDistanceKm,
  });

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'email': email,
      'password': password,
      'phone': phone,
      'licenseNumber': licenseNumber,
      'specialization': specialization,
      'qualification': qualification,
      'experience': experience,
      'address': address,
      'latitude': latitude,         // <-- ADDED TO JSON
      'longitude': longitude,
      'maxDistanceKm': maxDistanceKm,
    };
  }
}
