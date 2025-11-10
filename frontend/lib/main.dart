import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/medicare.dart';

void main() {
  runApp(ProviderScope(child: medicare()));
}

