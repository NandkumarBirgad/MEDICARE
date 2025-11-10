import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/Service/RegPatient.dart';
import 'package:frontend/models/patientRegModel.dart';

final patientServiceProvider = Provider<PatientService>((ref) => PatientService());

final patientRegistrationProvider =
    FutureProvider.family<Map<String, dynamic>, Patient>((ref, patient) async {
  final service = ref.read(patientServiceProvider);
  return await service.registerPatient(patient);
});
