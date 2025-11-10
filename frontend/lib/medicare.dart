import 'package:flutter/material.dart';
import 'package:frontend/Core/routes.dart';

class medicare extends StatelessWidget{
  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Medicare',
      routerConfig: AppRoutes.router,
    );
  }
}