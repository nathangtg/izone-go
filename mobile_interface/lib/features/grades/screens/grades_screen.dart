import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/app_top_bar.dart';
import '../models/grades_models.dart';
import '../providers/grades_provider.dart';

class GradesScreen extends ConsumerWidget {
  const GradesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final gradesAsync = ref.watch(gradesProvider);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: const AppTopBar(),
      body: SafeArea(
        child: gradesAsync.when(
          loading: () => const _LoadingState(),
          error: (error, _) => _ErrorState(
            error: error,
            onRetry: () => ref.read(gradesProvider.notifier).refresh(),
          ),
          data: (semesters) => _GradesBody(theme: theme, semesters: semesters),
        ),
      ),
    );
  }
}

class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 20),
          Text(
            'Loading all semesters…',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
            ),
          ),
        ],
      ),
    );
  }
}

class _GradesBody extends ConsumerWidget {
  final ThemeData theme;
  final List<SemesterResult> semesters;

  const _GradesBody({required this.theme, required this.semesters});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (semesters.isEmpty) {
      return const _EmptyState();
    }

    final selectedKey = ref.watch(selectedSemesterKeyProvider);
    final selected = semesters.firstWhere(
      (s) => s.semester.semesterKey == selectedKey,
      orElse: () => semesters.first,
    );

    return RefreshIndicator(
      onRefresh: () => ref.read(gradesProvider.notifier).refresh(),
      child: ListView(
        padding: const EdgeInsets.all(24).copyWith(bottom: 100),
        children: [
          const PageTitle('Grades'),
          const SizedBox(height: 4),
          _SemesterDropdown(
            theme: theme,
            semesters: semesters,
            selected: selected,
            onSelected: (key) => ref.read(selectedSemesterKeyProvider.notifier).select(key),
          ),
          const SizedBox(height: 20),
          _SemesterHeaderCard(theme: theme, semester: selected.semester),
          if (selected.progressReportUrl != null) ...[
            const SizedBox(height: 16),
            _DownloadReportButton(theme: theme, progressReportUrl: selected.progressReportUrl!),
          ],
          const SizedBox(height: 20),
          if (!selected.hasResults)
            _NotPublishedState(theme: theme)
          else ...[
            Text(
              'Subjects',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w900,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 16),
            ...selected.subjects.map((s) => _SubjectCard(theme: theme, subject: s)),
          ],
        ],
      ),
    );
  }
}

class _SemesterDropdown extends StatelessWidget {
  final ThemeData theme;
  final List<SemesterResult> semesters;
  final SemesterResult selected;
  final ValueChanged<String> onSelected;

  const _SemesterDropdown({
    required this.theme,
    required this.semesters,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.onSurface.withValues(alpha: 0.1)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: selected.semester.semesterKey,
          isExpanded: true,
          icon: Icon(Icons.keyboard_arrow_down_rounded, color: theme.colorScheme.primary),
          borderRadius: BorderRadius.circular(16),
          dropdownColor: theme.cardTheme.color,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: theme.colorScheme.onSurface,
          ),
          selectedItemBuilder: (context) => semesters
              .map((s) => Row(
                    children: [
                      Icon(Icons.school_rounded, size: 18, color: theme.colorScheme.primary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(s.semester.label, overflow: TextOverflow.ellipsis),
                      ),
                    ],
                  ))
              .toList(),
          items: semesters
              .map((s) => DropdownMenuItem<String>(
                    value: s.semester.semesterKey,
                    child: Text(s.semester.label),
                  ))
              .toList(),
          onChanged: (key) {
            if (key != null) onSelected(key);
          },
        ),
      ),
    );
  }
}

class _SemesterHeaderCard extends StatelessWidget {
  final ThemeData theme;
  final SemesterInfo semester;

  const _SemesterHeaderCard({required this.theme, required this.semester});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            theme.colorScheme.primary.withValues(alpha: 0.15),
            theme.colorScheme.secondary.withValues(alpha: 0.06),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: theme.colorScheme.primary.withValues(alpha: 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            semester.programName,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${semester.programCode} • ${semester.studyMode}',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _HeaderStat(theme: theme, label: 'Semester', value: '${semester.semesterNumber}'),
              ),
              Expanded(
                child: _HeaderStat(theme: theme, label: 'Intake', value: semester.intakeCode),
              ),
              Expanded(
                child: _HeaderStat(theme: theme, label: 'Grading', value: semester.gradingScheme),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeaderStat extends StatelessWidget {
  final ThemeData theme;
  final String label;
  final String value;

  const _HeaderStat({required this.theme, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: theme.colorScheme.primary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
          ),
        ),
      ],
    );
  }
}

/// `in_progress` means grade "EX" (exempted), not ongoing.
class _SubjectCard extends StatelessWidget {
  final ThemeData theme;
  final SubjectResult subject;

  const _SubjectCard({required this.theme, required this.subject});

  String _formatScore(double scored, double max) {
    final scoredStr = scored == scored.roundToDouble() ? scored.toInt().toString() : scored.toString();
    final maxStr = max == max.roundToDouble() ? max.toInt().toString() : max.toString();
    return '$scoredStr/$maxStr';
  }

  Color _gradeColor() {
    if (subject.inProgress) return theme.colorScheme.onSurface.withValues(alpha: 0.4);
    final grade = subject.grade.toUpperCase();
    if (grade.startsWith('A')) return const Color(0xFF10B981);
    if (grade.startsWith('B')) return theme.colorScheme.primary;
    if (grade.startsWith('C')) return const Color(0xFFF59E0B);
    if (grade.startsWith('D') || grade.startsWith('F')) return theme.colorScheme.error;
    return theme.colorScheme.onSurface.withValues(alpha: 0.6);
  }

  @override
  Widget build(BuildContext context) {
    final gradeColor = _gradeColor();

    final stats = <Widget>[];
    if (subject.continuousAssessment.scored != null) {
      stats.add(_ScoreStat(
        theme: theme,
        label: 'CA',
        value: _formatScore(subject.continuousAssessment.scored!, subject.continuousAssessment.max),
      ));
    }
    if (subject.finalAssessment.scored != null) {
      stats.add(_ScoreStat(
        theme: theme,
        label: 'FA',
        value: _formatScore(subject.finalAssessment.scored!, subject.finalAssessment.max),
      ));
    }
    if (subject.totalPercent != null) {
      stats.add(_ScoreStat(theme: theme, label: 'TOTAL', value: '${subject.totalPercent}%'));
    }
    stats.add(_ScoreStat(theme: theme, label: 'CREDITS', value: '${subject.creditHours}'));

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(18),
        border: Border(left: BorderSide(color: gradeColor, width: 4)),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      subject.code,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subject.title,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: gradeColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  subject.inProgress ? 'EXEMPTED' : subject.grade,
                  style: TextStyle(
                    fontSize: subject.inProgress ? 10 : 14,
                    fontWeight: FontWeight.w900,
                    letterSpacing: subject.inProgress ? 0.4 : 0,
                    color: gradeColor,
                  ),
                ),
              ),
            ],
          ),
          if (stats.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.03),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  for (int i = 0; i < stats.length; i++) ...[
                    if (i > 0) _VDivider(theme: theme),
                    Expanded(child: stats[i]),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ScoreStat extends StatelessWidget {
  final ThemeData theme;
  final String label;
  final String value;

  const _ScoreStat({required this.theme, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: theme.colorScheme.onSurface,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            fontSize: 9,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
          ),
        ),
      ],
    );
  }
}

class _VDivider extends StatelessWidget {
  final ThemeData theme;

  const _VDivider({required this.theme});

  @override
  Widget build(BuildContext context) {
    return Container(width: 1, height: 28, color: theme.colorScheme.onSurface.withValues(alpha: 0.08));
  }
}

class _DownloadReportButton extends ConsumerWidget {
  final ThemeData theme;
  final String progressReportUrl;

  const _DownloadReportButton({required this.theme, required this.progressReportUrl});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final downloadAsync = ref.watch(progressReportDownloadProvider);
    final isDownloadingThis = downloadAsync.isLoading && downloadAsync.value == progressReportUrl;

    ref.listen<AsyncValue<String?>>(progressReportDownloadProvider, (previous, next) {
      final error = next.error;
      if (error != null && context.mounted) {
        final message = error is GradesException ? error.message : 'Could not download the progress report.';
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      }
    });

    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton.icon(
        onPressed: isDownloadingThis
            ? null
            : () => ref.read(progressReportDownloadProvider.notifier).downloadAndOpen(progressReportUrl),
        icon: isDownloadingThis
            ? SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2, color: theme.colorScheme.primary),
              )
            : Icon(Icons.picture_as_pdf_rounded, size: 18, color: theme.colorScheme.primary),
        label: Text(
          isDownloadingThis ? 'Downloading…' : 'Download Progress Report',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: theme.colorScheme.primary),
        ),
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: theme.colorScheme.primary.withValues(alpha: 0.4)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
    );
  }
}

class _NotPublishedState extends StatelessWidget {
  final ThemeData theme;

  const _NotPublishedState({required this.theme});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.colorScheme.onSurface.withValues(alpha: 0.06)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.hourglass_empty_rounded, size: 56, color: theme.colorScheme.onSurface.withValues(alpha: 0.2)),
          const SizedBox(height: 16),
          Text(
            'Results Not Yet Published',
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Check back once this semester has been graded.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final Object error;
  final VoidCallback onRetry;

  const _ErrorState({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final message = error is GradesException ? (error as GradesException).message : 'Something went wrong.';

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: 64,
              color: theme.colorScheme.error.withValues(alpha: 0.6),
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.school_rounded, size: 64, color: theme.colorScheme.onSurface.withValues(alpha: 0.2)),
            const SizedBox(height: 16),
            Text(
              'No Semesters Found',
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
