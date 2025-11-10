import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/Providers/RegPatientProvider.dart';
import 'package:frontend/models/patientRegModel.dart';


class PatientRegistrationScreen extends ConsumerStatefulWidget {
  const PatientRegistrationScreen({super.key});

  @override
  ConsumerState<PatientRegistrationScreen> createState() =>
      _PatientRegistrationScreenState();
}

class _PatientRegistrationScreenState
    extends ConsumerState<PatientRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  final TextEditingController _phone = TextEditingController();
  final TextEditingController _dob = TextEditingController();
  final TextEditingController _address = TextEditingController();
  String _gender = "male";
  bool _isLoading = false;

  void _registerPatient() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final patient = Patient(
      name: _name.text.trim(),
      email: _email.text.trim(),
      password: _password.text.trim(),
      phone: _phone.text.trim(),
      dateOfBirth: _dob.text.trim(),
      gender: _gender,
      address: _address.text.trim(),
    );

    final response =
        await ref.read(patientServiceProvider).registerPatient(patient);

    setState(() => _isLoading = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(response['message'] ?? 'Something went wrong'),
        backgroundColor: response['success'] ? Colors.green : Colors.red,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.teal[50],
      appBar: AppBar(
        title: const Text("🧑‍🤝‍🧑 Patient Registration"),
        backgroundColor: Colors.teal,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeInOut,
          child: Card(
            elevation: 6,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    const Text(
                      "Register as a Patient",
                      style:
                          TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 20),
                    _buildTextField(_name, "Full Name", Icons.person),
                    _buildTextField(_email, "Email", Icons.email,
                        inputType: TextInputType.emailAddress),
                    _buildTextField(_password, "Password", Icons.lock,
                        obscure: true),
                    _buildTextField(_phone, "Phone", Icons.phone,
                        inputType: TextInputType.phone),
                    _buildTextField(_dob, "Date of Birth (YYYY-MM-DD)",
                        Icons.calendar_today),
                    const SizedBox(height: 10),
                    _genderSelector(),
                    _buildTextField(_address, "Address", Icons.home),
                    const SizedBox(height: 20),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.teal,
                          padding: const EdgeInsets.symmetric(
                              vertical: 14, horizontal: 30),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        icon: const Icon(Icons.check_circle_outline, size: 22),
                        label: _isLoading
                            ? const CircularProgressIndicator(
                                color: Colors.white)
                            : const Text(
                                "Register",
                                style: TextStyle(fontSize: 18),
                              ),
                        onPressed: _isLoading ? null : _registerPatient,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String label,
      IconData icon,
      {bool obscure = false, TextInputType inputType = TextInputType.text}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: TextFormField(
        controller: controller,
        obscureText: obscure,
        keyboardType: inputType,
        validator: (value) =>
            value == null || value.isEmpty ? 'Enter $label' : null,
        decoration: InputDecoration(
          prefixIcon: Icon(icon, color: Colors.teal),
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
    );
  }

  Widget _genderSelector() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Radio<String>(
          value: "male",
          groupValue: _gender,
          onChanged: (val) => setState(() => _gender = val!),
        ),
        const Text("Male 👨"),
        const SizedBox(width: 20),
        Radio<String>(
          value: "female",
          groupValue: _gender,
          onChanged: (val) => setState(() => _gender = val!),
        ),
        const Text("Female 👩"),
      ],
    );
  }
}
