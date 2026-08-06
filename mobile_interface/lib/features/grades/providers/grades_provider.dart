import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/services/api_service.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/grades_models.dart';

/// Sorted by end_date descending, not semester_number — that resets per
/// program level and would misorder across a program change.
final gradesProvider = AsyncNotifierProvider<GradesNotifier, List<SemesterResult>>(
  GradesNotifier.new,
);

class GradesNotifier extends AsyncNotifier<List<SemesterResult>> {
  @override
  Future<List<SemesterResult>> build() => _fetch();

  DateTime? _sortDate(SemesterResult s) =>
      DateTime.tryParse(s.semester.endDate) ?? DateTime.tryParse(s.semester.startDate);

  Future<List<SemesterResult>> _fetch() async {
    final api = ref.read(apiServiceProvider);
    final result = await api.getExamResults();

    if (result.isSuccess) {
      final response = ExamResultsResponse.fromJson(result.data!);
      final sorted = [...response.semesters]..sort((a, b) {
        final aDate = _sortDate(a);
        final bDate = _sortDate(b);
        if (aDate == null && bDate == null) return 0;
        if (aDate == null) return 1;
        if (bDate == null) return -1;
        return bDate.compareTo(aDate);
      });
      return sorted;
    }

    if (result.errorKind == ApiErrorKind.unauthorized) {
      await ref.read(authProvider.notifier).handleUnauthorized();
    }

    throw GradesException(result.error ?? 'Failed to load exam results.', result.errorKind);
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(_fetch);
  }
}

final selectedSemesterKeyProvider = NotifierProvider<SelectedSemesterKeyNotifier, String?>(
  SelectedSemesterKeyNotifier.new,
);

class SelectedSemesterKeyNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String key) => state = key;
}

/// State is the URL currently downloading, null = idle.
final progressReportDownloadProvider =
    AsyncNotifierProvider<ProgressReportDownloadNotifier, String?>(
  ProgressReportDownloadNotifier.new,
);

class ProgressReportDownloadNotifier extends AsyncNotifier<String?> {
  @override
  String? build() => null;

  Future<void> downloadAndOpen(String progressReportUrl) async {
    state = AsyncValue.data(progressReportUrl);

    final api = ref.read(apiServiceProvider);
    final result = await api.downloadExamResultsPdf(progressReportUrl);

    if (!result.isSuccess) {
      if (result.errorKind == ApiErrorKind.unauthorized) {
        await ref.read(authProvider.notifier).handleUnauthorized();
      }
      state = AsyncValue.error(
        GradesException(result.error ?? 'Failed to download progress report.', result.errorKind),
        StackTrace.current,
      );
      return;
    }

    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/progress_report.pdf');
      await file.writeAsBytes(result.data!, flush: true);
      final openResult = await OpenFilex.open(file.path);
      if (openResult.type != ResultType.done) {
        throw GradesException(
          openResult.message.isNotEmpty ? openResult.message : 'Could not open the PDF.',
          null,
        );
      }
      state = const AsyncValue.data(null);
    } catch (e) {
      state = AsyncValue.error(
        e is GradesException ? e : GradesException('Could not save or open the PDF.', null),
        StackTrace.current,
      );
    }
  }
}

class GradesException implements Exception {
  final String message;
  final ApiErrorKind? errorKind;

  GradesException(this.message, this.errorKind);

  @override
  String toString() => message;
}
