import 'package:frontend/Screens/Doctor/DoctorHomeScreen.dart';
import 'package:frontend/Screens/Patient/PatientHomeScreen.dart';
import 'package:frontend/Screens/RoleSelection.dart';
import 'package:frontend/Screens/SplashScreen.dart';
import 'package:frontend/Screens/auth/DoctorRegScreen.dart';
import 'package:frontend/Screens/auth/LoginScreen.dart';
import 'package:frontend/Screens/auth/PatientRegScreen.dart';
import 'package:frontend/Screens/videoCallScreen.dart';
import 'package:go_router/go_router.dart';

class AppRoutes{
  static final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (context, state) => SplashScreen()),
      GoRoute(path: '/RoleSelection', builder: (context, state) => RoleSelectionScreen()),
      GoRoute(path: '/DoctorRegister', builder: (context, state) => DoctorRegisterScreen()),
      GoRoute(path: '/PatientRegister', builder: (context, state) => PatientRegistrationScreen()),
      GoRoute(path: '/Login', builder: (context, state) => LoginScreen()),
      GoRoute(path: '/DoctorHome', builder: (context, state) => DoctorHomeScreen()),
      GoRoute(path: '/PatientHome', builder: (context, state) => PatientHomeScreen()),
      GoRoute(path: '/VideoCall', builder: (context, state) => VideoCallScreen())
    ]
    
  );
}