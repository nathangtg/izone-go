import 'package:flutter/material.dart';
import '../../models/timetable_class.dart';

class TimetablePage extends StatefulWidget {
  const TimetablePage({super.key});

  @override
  State<TimetablePage> createState() => _TimetablePageState();
}

class _TimetablePageState extends State<TimetablePage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  
  final List<Map<String, String>> daysOfWeek = [
    {'day': 'Mon', 'date': '8 Jun'},
    {'day': 'Tue', 'date': '9 Jun'},
    {'day': 'Wed', 'date': '10 Jun'},
    {'day': 'Thu', 'date': '11 Jun'},
    {'day': 'Fri', 'date': '12 Jun'},
    {'day': 'Sat', 'date': '13 Jun'},
    {'day': 'Sun', 'date': '14 Jun'},
  ];

  // Temporary mock data for the UI
  final List<ClassEntry> mockClasses = [
    ClassEntry(
      day: 'Monday',
      date: '8 Jun 2026',
      time: '08:30 AM - 10:30 AM',
      code: 'PRJ3213 (L)',
      subject: 'CAPSTONE PROJECT 1',
      grouping: 'G1',
      venue: 'Lab 1',
      lecturer: 'Dr. Smith',
    ),
    ClassEntry(
      day: 'Monday',
      date: '8 Jun 2026',
      time: '11:00 AM - 01:00 PM',
      code: 'PRG1234 (T)',
      subject: 'PROGRAMMING FUNDAMENTALS',
      grouping: 'T2',
      venue: 'Room 201',
      lecturer: 'Mr. John',
    ),
    ClassEntry(
      day: 'Tuesday',
      date: '9 Jun 2026',
      time: '02:00 PM - 04:00 PM',
      code: 'DBA2222 (L)',
      subject: 'DATABASE ADMINISTRATION',
      grouping: 'G3',
      venue: 'Lab 3',
      lecturer: 'Dr. Jane',
    ),
    ClassEntry(
      day: 'Wednesday',
      date: '10 Jun 2026',
      time: '10:00 AM - 12:00 PM',
      code: 'HCI402 (L)',
      subject: 'HUMAN-COMPUTER INTERACTION',
      grouping: 'G1',
      venue: 'Arts Hall 101',
      lecturer: 'Prof. Al-Fayed',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: daysOfWeek.length, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Color _getSubjectColor(String subject) {
    final colors = [
      const Color(0xFF4F46E5), // Indigo
      const Color(0xFFE11D48), // Rose
      const Color(0xFF059669), // Emerald
      const Color(0xFF7C3AED), // Violet
      const Color(0xFFD97706), // Amber
      const Color(0xFF0891B2), // Cyan
    ];
    return colors[subject.hashCode.abs() % colors.length];
  }

  List<ClassEntry> _getClassesForDay(String shortDay) {
    const dayMap = {
      'Mon': 'Monday', 'Tue': 'Tuesday', 'Wed': 'Wednesday',
      'Thu': 'Thursday', 'Fri': 'Friday', 'Sat': 'Saturday', 'Sun': 'Sunday'
    };
    final fullDay = dayMap[shortDay]!;
    
    return mockClasses.where((cls) => cls.day == fullDay).toList();
  }

  int _currentWeek = 4;
  bool _isExams = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const SizedBox(height: 16), // Explicit top breathing room
            // Custom Header
            Text(
              'TIMETABLE',
              style: TextStyle(
                color: theme.colorScheme.primary,
                fontSize: 20,
                letterSpacing: 2.0,
                fontWeight: FontWeight.w900,
                fontFamily: 'Helvetica',
              ),
            ),
            const SizedBox(height: 24),

            // Classes vs Exams Toggle
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 24),
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _isExams = false),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: !_isExams ? theme.cardTheme.color : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: !_isExams ? [
                            BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4, offset: const Offset(0, 2))
                          ] : [],
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'Classes',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: !_isExams ? theme.colorScheme.primary : theme.colorScheme.onSurface.withValues(alpha: 0.5),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _isExams = true),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: _isExams ? theme.cardTheme.color : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: _isExams ? [
                            BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4, offset: const Offset(0, 2))
                          ] : [],
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'Examinations',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: _isExams ? theme.colorScheme.primary : theme.colorScheme.onSurface.withValues(alpha: 0.5),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            
            // Week Selector
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left_rounded),
                    onPressed: () {
                      if (_currentWeek > 1) setState(() => _currentWeek--);
                    },
                    color: theme.colorScheme.primary,
                    style: IconButton.styleFrom(backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.1)),
                  ),
                  Text(
                    'Week $_currentWeek',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right_rounded),
                    onPressed: () {
                      if (_currentWeek < 14) setState(() => _currentWeek++);
                    },
                    color: theme.colorScheme.primary,
                    style: IconButton.styleFrom(backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.1)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Days of the Week TabBar
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: theme.cardTheme.color,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: theme.colorScheme.onSurface.withValues(alpha: 0.05)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.02),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: TabBar(
                controller: _tabController,
                isScrollable: true,
                tabAlignment: TabAlignment.center,
                indicatorSize: TabBarIndicatorSize.tab,
                indicator: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: theme.colorScheme.primary,
                  boxShadow: [
                    BoxShadow(
                      color: theme.colorScheme.primary.withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                labelColor: Colors.white,
                unselectedLabelColor: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                dividerColor: Colors.transparent,
                padding: const EdgeInsets.all(4),
                labelPadding: const EdgeInsets.symmetric(horizontal: 4),
                tabs: daysOfWeek.map((dayData) => Tab(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    alignment: Alignment.center,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          dayData['day']!,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          dayData['date']!,
                          style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 10),
                        ),
                      ],
                    ),
                  ),
                )).toList(),
              ),
            ),
            
            // Expanded body for TabBarView
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: daysOfWeek.map((dayData) {
          if (_isExams) {
            // Exam View Body
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.assignment_rounded, 
                    size: 64, 
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.2)
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No Exams Scheduled',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Check back closer to finals week.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
                    ),
                  ),
                ],
              ),
            );
          } else {
            // Class View Body
            final dayClasses = _getClassesForDay(dayData['day']!);
            
            if (dayClasses.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.event_busy_rounded, 
                      size: 64, 
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.2)
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'No Classes Today',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(24).copyWith(bottom: 100),
              itemCount: dayClasses.length,
              itemBuilder: (context, index) {
                return _buildModernClassCard(dayClasses[index], context);
              },
            );
          }
        }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModernClassCard(ClassEntry cls, BuildContext context) {
    final Color subjectColor = _getSubjectColor(cls.subject);
    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: theme.colorScheme.onSurface.withValues(alpha: 0.05), width: 1),
      ),
      child: Container(
        decoration: BoxDecoration(
          border: Border(
            left: BorderSide(color: subjectColor, width: 6),
          ),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              // Future feature: View class details
            },
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header row: Subject Name and Badge
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          cls.subject,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: theme.colorScheme.onSurface,
                            height: 1.3,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: subjectColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          cls.code,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: subjectColor,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  // Details section
                  _buildDetailItem(Icons.schedule_rounded, cls.time, theme),
                  const SizedBox(height: 12),
                  _buildDetailItem(Icons.room_rounded, '${cls.venue} • ${cls.grouping}', theme),
                  const SizedBox(height: 12),
                  _buildDetailItem(Icons.person_rounded, cls.lecturer, theme),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDetailItem(IconData icon, String text, ThemeData theme) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(icon, size: 18, color: theme.colorScheme.onSurface.withValues(alpha: 0.4)),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
            ),
          ),
        ),
      ],
    );
  }
}
