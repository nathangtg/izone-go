import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/api_service.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/attendance_models.dart';

/// Backend returns a bare list with no built-in aggregation — totals and
/// breakdowns are computed client-side in the screen.
final checkinHistoryProvider =
    AsyncNotifierProvider<CheckinHistoryNotifier, List<CheckinHistoryItem>>(
  CheckinHistoryNotifier.new,
);

class CheckinHistoryNotifier extends AsyncNotifier<List<CheckinHistoryItem>> {
  @override
  Future<List<CheckinHistoryItem>> build() => _fetch();

  Future<List<CheckinHistoryItem>> _fetch() async {
    final api = ref.read(apiServiceProvider);
    final result = await api.getCheckinHistory();

    if (result.isSuccess) {
      return result.data!.map((e) => CheckinHistoryItem.fromJson(e as Map<String, dynamic>)).toList();
    }

    if (result.errorKind == ApiErrorKind.unauthorized) {
      await ref.read(authProvider.notifier).handleUnauthorized();
    }

    throw AttendanceException(result.error ?? 'Failed to load check-in history.', result.errorKind);
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(_fetch);
  }
}

/// The backend exposes no total-classes-held denominator anywhere, so a
/// true attendance percentage cannot be computed — only raw absence counts.
final absenceListProvider =
    AsyncNotifierProvider<AbsenceListNotifier, AttendanceResponse>(
  AbsenceListNotifier.new,
);

class AbsenceListNotifier extends AsyncNotifier<AttendanceResponse> {
  @override
  Future<AttendanceResponse> build() => _fetch();

  Future<AttendanceResponse> _fetch() async {
    final api = ref.read(apiServiceProvider);
    final result = await api.getAttendance();

    if (result.isSuccess) {
      return AttendanceResponse.fromJson(result.data!);
    }

    if (result.errorKind == ApiErrorKind.unauthorized) {
      await ref.read(authProvider.notifier).handleUnauthorized();
    }

    throw AttendanceException(result.error ?? 'Failed to load absence list.', result.errorKind);
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(_fetch);
  }
}

class AttendanceException implements Exception {
  final String message;
  final ApiErrorKind? errorKind;

  AttendanceException(this.message, this.errorKind);

  @override
  String toString() => message;
}
