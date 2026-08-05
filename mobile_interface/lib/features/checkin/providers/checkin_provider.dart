import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/api_service.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/checkin_model.dart';

/// State is [CheckinResult]? — null means "no submission yet", distinct
/// from a genuine past success sitting in state.
final checkinProvider = AsyncNotifierProvider<CheckinNotifier, CheckinResult?>(
  CheckinNotifier.new,
);

class CheckinNotifier extends AsyncNotifier<CheckinResult?> {
  @override
  CheckinResult? build() => null;

  Future<void> submit(String checkinCode) async {
    state = const AsyncValue.loading();

    final api = ref.read(apiServiceProvider);
    final result = await api.checkinNow(checkinCode);

    if (result.isSuccess) {
      state = AsyncValue.data(CheckinResult.fromJson(result.data!));
      return;
    }

    if (result.errorKind == ApiErrorKind.unauthorized) {
      await ref.read(authProvider.notifier).handleUnauthorized();
    }

    state = AsyncValue.error(
      CheckinException(result.error ?? 'Check-in failed. Please try again.', result.errorKind),
      StackTrace.current,
    );
  }

  void reset() => state = const AsyncValue.data(null);
}

class CheckinException implements Exception {
  final String message;
  final ApiErrorKind? errorKind;

  CheckinException(this.message, this.errorKind);

  @override
  String toString() => message;
}
