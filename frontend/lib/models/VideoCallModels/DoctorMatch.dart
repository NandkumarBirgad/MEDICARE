class DoctorMatch {
  final int doctorId;
  final String name;
  final String email;
  final String? specialization;
  final double distance;
  final bool isAvailable;

  DoctorMatch({
    required this.doctorId,
    required this.name,
    required this.email,
    this.specialization,
    required this.distance,
    required this.isAvailable,
  });

  factory DoctorMatch.fromJson(Map<String, dynamic> json) {
    return DoctorMatch(
      doctorId: json['doctorId'],
      name: json['name'],
      email: json['email'],
      specialization: json['specialization'],
      distance: (json['distance'] as num).toDouble(),
      isAvailable: json['isAvailable'] ?? true,
    );
  }
}
