import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/Providers/LoginProvider.dart';
import 'package:frontend/Service/videoCallService.dart';

final videoApiServiceProvider = Provider<VideoApiService>((ref) {
  final tokenAsync = ref.watch(tokenProvider);

  final token = tokenAsync.asData?.value;
  if (token == null) {
    throw Exception('Token not available yet');
  }
  return VideoApiService(token);
});
