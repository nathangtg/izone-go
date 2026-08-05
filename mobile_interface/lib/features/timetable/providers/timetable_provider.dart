import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/api_service.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/timetable_models.dart';

/// Neither this nor [examTimetableProvider] takes a week/date argument —
/// the backend has no such parameter on either endpoint; both always scrape
/// whatever iZone renders as "now".
final timetableProvider = AsyncNotifierProvider<TimetableNotifier, TimetableResponse>(
  TimetableNotifier.new,
);

class TimetableNotifier extends AsyncNotifier<TimetableResponse> {
  @override
  Future<TimetableResponse> build() => _fetch();

  Future<TimetableResponse> _fetch() async {
    final api = ref.read(apiServiceProvider);
    final result = await api.getTimetable();

    if (result.isSuccess) {
      return TimetableResponse.fromJson(result.data!);
    }

    if (result.errorKind == ApiErrorKind.unauthorized) {
      await ref.read(authProvider.notifier).handleUnauthorized();
    }

    throw TimetableException(result.error ?? 'Failed to load timetable.', result.errorKind);
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(_fetch);
  }
}

final examTimetableProvider =
    AsyncNotifierProvider<ExamTimetableNotifier, ExamTimetableResponse>(
  ExamTimetableNotifier.new,
);

class ExamTimetableNotifier extends AsyncNotifier<ExamTimetableResponse> {
  @override
  Future<ExamTimetableResponse> build() => _fetch();

  Future<ExamTimetableResponse> _fetch() async {
    final api = ref.read(apiServiceProvider);
    final result = await api.getExamTimetable();

    if (result.isSuccess) {
      return ExamTimetableResponse.fromJson(result.data!);
    }

    if (result.errorKind == ApiErrorKind.unauthorized) {
      await ref.read(authProvider.notifier).handleUnauthorized();
    }

    throw TimetableException(result.error ?? 'Failed to load exam timetable.', result.errorKind);
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(_fetch);
  }
}

class TimetableException implements Exception {
  final String message;
  final ApiErrorKind? errorKind;

  TimetableException(this.message, this.errorKind);

  @override
  String toString() => message;
}
