import 'package:flutter/material.dart';
import 'package:frontend/Providers/CallProvider.dart';
import 'package:frontend/Screens/videoCall.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

class PatientHomeScreen extends ConsumerStatefulWidget {
  const PatientHomeScreen({super.key});
  
  @override
  ConsumerState<PatientHomeScreen> createState() => _PatientHomeScreenState();
}

class _PatientHomeScreenState extends ConsumerState<PatientHomeScreen> with SingleTickerProviderStateMixin {
  
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..repeat(reverse: true);

    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.05).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut)
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }
  
  // --- Emergency Handler with Full Integration ---
  Future<void> _handleEmergencySignal() async {
    // Check permissions first
    final permissionsGranted = await _checkAndRequestPermissions();
    if (!permissionsGranted) {
      _showPermissionDialog();
      return;
    }

    // Show loading dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: Card(
          child: Padding(
            padding: EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Finding nearest doctor...'),
              ],
            ),
          ),
        ),
      ),
    );

    try {
      // Get the video call controller
      final controller = ref.read(videoCallControllerProvider);
      
      // Initiate emergency call
      await controller.handleEmergencyCall();

      // Close loading dialog
      if (mounted) context.pop();

      // Listen for call state changes
      final callData = ref.read(callStateProvider);
      
      if (callData.state == CallState.error) {
        // Show error
        _showErrorDialog(callData.errorMessage ?? 'Failed to connect to doctor');
      } else if (callData.state == CallState.ringing || 
                 callData.state == CallState.connecting ||
                 callData.state == CallState.connected) {
        // Navigate to video call screen
        context.push('/VideoCall');
      }
    } catch (e) {
      // Close loading dialog
      if (mounted) context.pop();
      
      // Show error
      _showErrorDialog('Emergency call failed: ${e.toString()}');
    }
  }

  // Check and request necessary permissions
  Future<bool> _checkAndRequestPermissions() async {
    Map<Permission, PermissionStatus> statuses = await [
      Permission.camera,
      Permission.microphone,
      Permission.location,
    ].request();

    bool allGranted = statuses.values.every((status) => status.isGranted);
    
    if (!allGranted) {
      print('❌ Some permissions denied:');
      statuses.forEach((permission, status) {
        print('  - $permission: $status');
      });
    }

    return allGranted;
  }

  void _showPermissionDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Permissions Required'),
        content: const Text(
          'Camera, microphone, and location permissions are required for emergency video calls. Please grant all permissions to continue.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              openAppSettings();
            },
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Error'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _navigateToProfile() {
    context.push('/Profile');
  }

  void _navigateToAppointments() {
     context.push('/appointments');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    // Watch call state for automatic navigation
    ref.listen<CallData>(callStateProvider, (previous, next) {
      // If call state changes to error after screen is built
      if (next.state == CallState.error && previous?.state != CallState.error) {
        _showErrorDialog(next.errorMessage ?? 'An error occurred');
      }
    });
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Health Compass', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.person_outline, size: 28, color: Colors.blueGrey),
            onPressed: _navigateToProfile,
            tooltip: 'Profile Settings',
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildWelcomeCard(theme),
            
            const SizedBox(height: 30),
            
            // --- EMERGENCY BUTTON (BIG RED BUTTON) ---
            Center(
              child: ScaleTransition(
                scale: _scaleAnimation,
                child: Container(
                  width: 220,
                  height: 220,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.red.withOpacity(0.5),
                        blurRadius: 15,
                        spreadRadius: 5,
                      ),
                    ],
                  ),
                  child: FloatingActionButton(
                    heroTag: "emergency_button",
                    onPressed: _handleEmergencySignal,
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                    tooltip: 'Emergency Alert - Connect to Doctor',
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.video_call, size: 80),
                        SizedBox(height: 5),
                        Text('EMERGENCY', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        Text('VIDEO CALL', style: TextStyle(fontSize: 12)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            
            const SizedBox(height: 20),
            
            // Emergency info text
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 30),
                child: Text(
                  'Press for instant video consultation with nearest available doctor',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.grey,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
            
            const SizedBox(height: 30),
            
            // --- Quick Actions/Features Grid ---
            Text('Quick Actions', style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 15),

            GridView.count(
              crossAxisCount: 2,
              crossAxisSpacing: 15,
              mainAxisSpacing: 15,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _buildFeatureCard(
                  icon: Icons.calendar_month,
                  title: 'Appointments',
                  color: Colors.blue.shade300,
                  onTap: _navigateToAppointments,
                ),
                _buildFeatureCard(
                  icon: Icons.receipt_long,
                  title: 'Prescriptions',
                  color: Colors.teal.shade300,
                  onTap: () {},
                ),
                _buildFeatureCard(
                  icon: Icons.history,
                  title: 'Call History',
                  color: Colors.orange.shade300,
                  onTap: () {
                    // Navigate to call history screen
                  },
                ),
                 _buildFeatureCard(
                  icon: Icons.location_on,
                  title: 'Find Clinic',
                  color: Colors.purple.shade300,
                  onTap: () {},
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeatureCard({
    required IconData icon,
    required String title,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 40, color: color),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWelcomeCard(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(15),
        gradient: LinearGradient(
          colors: [Colors.blue.shade50, Colors.blue.shade100],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hello,', 
                  style: theme.textTheme.titleMedium,
                ),
                Text(
                  'Your Health First',
                  style: theme.textTheme.headlineLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: Colors.blueAccent,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Emergency video consultation available 24/7',
                  style: TextStyle(color: Colors.blueGrey, fontSize: 14),
                ),
              ],
            ),
          ),
          const Icon(Icons.favorite_border, size: 50, color: Colors.redAccent),
        ],
      ),
    );
  }
}