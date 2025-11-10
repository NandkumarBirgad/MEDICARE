import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart'; // <-- Import geolocator
import 'package:frontend/models/doctorRegistrationModel.dart';
import 'package:frontend/Providers/RegDOctorProvider.dart';
import 'package:go_router/go_router.dart'; 
// Assuming DoctorRegistrationState is the State class used by the provider

class DoctorRegisterScreen extends ConsumerStatefulWidget {
  const DoctorRegisterScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<DoctorRegisterScreen> createState() => _DoctorRegisterScreenState();
}

class _DoctorRegisterScreenState extends ConsumerState<DoctorRegisterScreen> {
  // Controllers
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _phoneController = TextEditingController();
  final _licenseController = TextEditingController();
  final _specializationController = TextEditingController();
  final _qualificationController = TextEditingController();
  final _experienceController = TextEditingController();
  final _addressController = TextEditingController();
  final _distanceController = TextEditingController(text: '5');
  
  // State for fetched coordinates
  double? _currentLat;
  double? _currentLng;
  String _locationStatus = 'Tap to get current location';

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    // Dispose other controllers here...
    _addressController.dispose();
    _distanceController.dispose();
    super.dispose();
  }

  // --- LOCATION LOGIC ---
  Future<void> _getCurrentLocation() async {
    setState(() {
      _locationStatus = 'Fetching location...';
    });

    try {
      // 1. Check Service and Permissions
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw Exception('Location services are disabled. Please enable them.');
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw Exception('Location permissions were denied.');
        }
      }
      if (permission == LocationPermission.deniedForever) {
        throw Exception('Location permissions are permanently denied, we cannot request permissions.');
      }

      // 2. Get Position
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high
      );

      setState(() {
        _currentLat = position.latitude;
        _currentLng = position.longitude;
        _locationStatus = 'Location captured successfully!';
      });

    } catch (e) {
      print('Location Error: $e');
      setState(() {
        _locationStatus = 'Error getting location: ${e.toString().split(':')[0]}';
        _currentLat = null;
        _currentLng = null;
      });
      // Optionally show a SnackBar error here
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_locationStatus)));
      }
    }
  }


  // --- SUBMISSION LOGIC ---
  Future<void> _handleRegistration(WidgetRef ref) async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_currentLat == null || _currentLng == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please capture your current location first.')),
      );
      return;
    }
    
    final doctorNotifier = ref.read(doctorRegistrationProvider.notifier);
    
    final doctor = Doctor(
      name: _nameController.text.trim(),
      email: _emailController.text.trim(),
      password: _passwordController.text.trim(),
      phone: _phoneController.text.trim(),
      licenseNumber: _licenseController.text.trim(),
      specialization: _specializationController.text.trim(),
      qualification: _qualificationController.text.trim(),
      experience: int.tryParse(_experienceController.text) ?? 0,
      address: _addressController.text.trim(),
      latitude: _currentLat!,        // <-- PASSING FETCHED LAT
      longitude: _currentLng!,       // <-- PASSING FETCHED LNG
      maxDistanceKm: int.tryParse(_distanceController.text) ?? 5,
    );

    await doctorNotifier.registerDoctor(doctor);
    
    // Use read() to access the state after the async operation completes
    final doctorState = ref.read(doctorRegistrationProvider); 

    if (doctorState.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(doctorState.message ?? 'Success')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(doctorState.message ?? 'Error')),
      );
    }
  }
  void _navigateToLogin() {
    context.go('/Login');
  }


  @override
  Widget build(BuildContext context) {
    // Watch the provider here to rebuild the UI based on loading/success state
    final doctorState = ref.watch(doctorRegistrationProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Doctor Registration'),
        backgroundColor: Colors.blueAccent,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              const Icon(Icons.medical_information, size: 70, color: Colors.blueAccent),
              const SizedBox(height: 20),
              // --- Form Fields ---
              _buildTextField(_nameController, 'Full Name'),
              _buildTextField(_emailController, 'Email', type: TextInputType.emailAddress),
              _buildTextField(_passwordController, 'Password', isPassword: true),
              _buildTextField(_phoneController, 'Phone', type: TextInputType.phone),
              _buildTextField(_licenseController, 'License Number'),
              _buildTextField(_specializationController, 'Specialization'),
              _buildTextField(_qualificationController, 'Qualification'),
              _buildTextField(_experienceController, 'Experience (years)', type: TextInputType.number),
              _buildTextField(_addressController, 'Address'),
              _buildTextField(_distanceController, 'Max Distance (km)', type: TextInputType.number),
              const SizedBox(height: 20),
              
              // --- Location Button ---
              ElevatedButton.icon(
                onPressed: _getCurrentLocation,
                icon: const Icon(Icons.location_on),
                label: Text(_locationStatus),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 50),
                  backgroundColor: _currentLat != null ? Colors.green : Colors.orange,
                  foregroundColor: Colors.white,
                ),
              ),
              if (_currentLat != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Text('Lat: ${_currentLat!.toStringAsFixed(6)}, Lng: ${_currentLng!.toStringAsFixed(6)}', style: const TextStyle(fontSize: 12)),
                ),
              
              const SizedBox(height: 20),

              // --- Registration Button ---
              doctorState.isLoading
                  ? const CircularProgressIndicator()
                  : ElevatedButton(
                      onPressed: () => _handleRegistration(ref), // Pass ref to helper method
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blueAccent,
                        minimumSize: const Size(double.infinity, 50),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Register Doctor',
                        style: TextStyle(color: Colors.white, fontSize: 16),
                      ),
                    ),
                    const SizedBox(height: 15),
              TextButton(
                onPressed: doctorState.isLoading ? null : _navigateToLogin,
                child: const Text(
                  'Already have an account? Login here',
                  style: TextStyle(color: Colors.blueGrey, fontSize: 14),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Widget helper method remains the same
  Widget _buildTextField(TextEditingController controller, String label,
      {bool isPassword = false, TextInputType type = TextInputType.text}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        obscureText: isPassword,
        keyboardType: type,
        validator: (v) => v == null || v.isEmpty ? 'Enter $label' : null,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
    );
  }
}