import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

const _greetings = ['Welcome back', 'Good day', 'Hello again', 'Welcome'];

/// Picked once per app session, not per rebuild.
final greetingProvider = Provider<String>((ref) {
  return _greetings[Random().nextInt(_greetings.length)];
});
