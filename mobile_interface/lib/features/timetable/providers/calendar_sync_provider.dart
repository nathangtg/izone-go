import 'dart:convert';

import 'package:device_calendar/device_calendar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../auth/providers/auth_provider.dart';
import '../models/timetable_models.dart';

const _calendarIdStorageKey = 'timetable_calendar_id';
const _eventIdMapStorageKey = 'timetable_calendar_event_ids';
const _calendarName = 'IzoneGo Timetable';
const _localAccountType = 'LOCAL';

/// Uniquely identifies one class slot, so repeat syncs update instead of duplicate.
String _slotKey(ClassEntry cls) =>
    '${cls.code}|${cls.day}|${cls.date}|${cls.time}';

enum CalendarSyncStatus { idle, syncing, success, permissionDenied, failure }

class CalendarSyncResult {
  final CalendarSyncStatus status;
  final int addedCount;
  final int updatedCount;
  final int skippedCount;
  final String? message;

  const CalendarSyncResult({
    required this.status,
    this.addedCount = 0,
    this.updatedCount = 0,
    this.skippedCount = 0,
    this.message,
  });
}

final deviceCalendarPluginProvider = Provider<DeviceCalendarPlugin>(
  (ref) => DeviceCalendarPlugin(),
);

final calendarSyncProvider =
    AsyncNotifierProvider<CalendarSyncNotifier, CalendarSyncResult>(
      CalendarSyncNotifier.new,
    );

class CalendarSyncNotifier extends AsyncNotifier<CalendarSyncResult> {
  static bool _tzInitialized = false;

  @override
  CalendarSyncResult build() =>
      const CalendarSyncResult(status: CalendarSyncStatus.idle);

  FlutterSecureStorage get _storage => ref.read(secureStorageProvider);
  DeviceCalendarPlugin get _plugin => ref.read(deviceCalendarPluginProvider);

  /// `timezone` defaults to UTC; `flutter_timezone` resolves the device's real zone.
  Future<tz.Location> _localLocation() async {
    if (!_tzInitialized) {
      tzdata.initializeTimeZones();
      _tzInitialized = true;
    }
    final deviceTimezone = await FlutterTimezone.getLocalTimezone();
    return tz.getLocation(deviceTimezone.identifier);
  }

  Future<Map<String, String>> _readEventIdMap() async {
    final raw = await _storage.read(key: _eventIdMapStorageKey);
    if (raw == null) return {};
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return decoded.map((key, value) => MapEntry(key, value as String));
  }

  Future<void> _writeEventIdMap(Map<String, String> map) async {
    await _storage.write(key: _eventIdMapStorageKey, value: jsonEncode(map));
  }

  /// Google Calendar hides LOCAL-type calendars, so prefer an existing
  /// writable account-backed calendar over creating a dedicated one.
  Future<String?> _getOrCreateCalendarId() async {
    final storedId = await _storage.read(key: _calendarIdStorageKey);
    final calendarsResult = await _plugin.retrieveCalendars();
    final calendars = calendarsResult.data;

    if (storedId != null) {
      if (calendars != null && calendars.any((c) => c.id == storedId)) {
        return storedId;
      }
      // Stored id is stale (calendar deleted on-device) — recreate.
      await _storage.delete(key: _eventIdMapStorageKey);
    }

    final writable = calendars
        ?.where(
          (c) => c.isReadOnly != true && c.accountType != _localAccountType,
        )
        .toList();
    if (writable != null && writable.isNotEmpty) {
      final chosen = writable.firstWhere(
        (c) => c.isDefault == true,
        orElse: () => writable.first,
      );
      final id = chosen.id!;
      await _storage.write(key: _calendarIdStorageKey, value: id);
      return id;
    }

    final createResult = await _plugin.createCalendar(
      _calendarName,
      localAccountName: _calendarName,
    );
    if (!createResult.isSuccess || createResult.data == null) return null;

    final newId = createResult.data!;
    await _storage.write(key: _calendarIdStorageKey, value: newId);
    return newId;
  }

  /// Syncs this week's classes into the user's calendar. No recurrence — the
  /// API only ever returns the current week.
  Future<void> syncClasses(List<ClassEntry> classes) async {
    state = const AsyncValue.data(
      CalendarSyncResult(status: CalendarSyncStatus.syncing),
    );

    final permissionResult = await _ensurePermissions();
    if (!permissionResult) {
      state = const AsyncValue.data(
        CalendarSyncResult(
          status: CalendarSyncStatus.permissionDenied,
          message:
              'Calendar access was denied. Enable it in your device settings to add classes to your calendar.',
        ),
      );
      return;
    }

    final calendarId = await _getOrCreateCalendarId();
    if (calendarId == null) {
      state = const AsyncValue.data(
        CalendarSyncResult(
          status: CalendarSyncStatus.failure,
          message: 'Could not access your device calendar.',
        ),
      );
      return;
    }

    final parsable = <ClassEntry>[];
    for (final cls in classes) {
      final schedule = _parseSchedule(cls);
      if (schedule != null) parsable.add(cls);
    }

    if (parsable.isEmpty) {
      state = const AsyncValue.data(
        CalendarSyncResult(
          status: CalendarSyncStatus.failure,
          message: 'No classes with a valid date/time were found to add.',
        ),
      );
      return;
    }

    final location = await _localLocation();
    final eventIdMap = await _readEventIdMap();
    int added = 0;
    int updated = 0;
    int skipped = 0;

    for (final cls in parsable) {
      final schedule = _parseSchedule(cls)!;
      final slotKey = _slotKey(cls);
      final existingEventId = eventIdMap[slotKey];

      final event = Event(
        calendarId,
        eventId: existingEventId,
        title: cls.subject,
        start: tz.TZDateTime.from(schedule.$1, location),
        end: tz.TZDateTime.from(schedule.$2, location),
        description: [
          if (cls.code.isNotEmpty) cls.code,
          if (cls.grouping.isNotEmpty) 'Group ${cls.grouping}',
          if (cls.lecturer.isNotEmpty) cls.lecturer,
        ].join('\n'),
      )..location = cls.venue.isNotEmpty ? cls.venue : null;

      final result = await _plugin.createOrUpdateEvent(event);
      if (result != null && result.isSuccess && result.data != null) {
        eventIdMap[slotKey] = result.data!;
        if (existingEventId != null) {
          updated++;
        } else {
          added++;
        }
      } else {
        skipped++;
      }
    }

    await _writeEventIdMap(eventIdMap);

    state = AsyncValue.data(
      CalendarSyncResult(
        status: skipped == parsable.length
            ? CalendarSyncStatus.failure
            : CalendarSyncStatus.success,
        addedCount: added,
        updatedCount: updated,
        skippedCount: skipped,
      ),
    );
  }

  Future<bool> _ensurePermissions() async {
    final hasPermissions = await _plugin.hasPermissions();
    if (hasPermissions.isSuccess && hasPermissions.data == true) return true;

    final requestResult = await _plugin.requestPermissions();
    return requestResult.isSuccess && requestResult.data == true;
  }

  /// Mirrors `features/home/providers/schedule_utils.dart`'s parsing, duplicated
  /// to avoid a cross-feature import per CONVENTIONS.md §1.
  (DateTime, DateTime)? _parseSchedule(ClassEntry cls) {
    final day = _parseDate(cls.date);
    if (day == null) return null;

    final parts = cls.time.split(RegExp(r'\s*-\s*'));
    if (parts.length != 2) return null;

    final start = _parseTimeOfDay(day, parts[0]);
    final end = _parseTimeOfDay(day, parts[1]);
    if (start == null || end == null) return null;

    return (start, end);
  }

  static const _months = {
    'Jan': 1,
    'Feb': 2,
    'Mar': 3,
    'Apr': 4,
    'May': 5,
    'Jun': 6,
    'Jul': 7,
    'Aug': 8,
    'Sep': 9,
    'Oct': 10,
    'Nov': 11,
    'Dec': 12,
  };

  DateTime? _parseDate(String date) {
    final match = RegExp(
      r'^(\d{1,2})\s+(\w{3})\s+(\d{4})$',
    ).firstMatch(date.trim());
    if (match == null) return null;
    final month = _months[match.group(2)];
    if (month == null) return null;
    return DateTime(
      int.parse(match.group(3)!),
      month,
      int.parse(match.group(1)!),
    );
  }

  DateTime? _parseTimeOfDay(DateTime day, String time) {
    final match = RegExp(
      r'^(\d{1,2}):(\d{2})\s*(AM|PM)$',
      caseSensitive: false,
    ).firstMatch(time.trim());
    if (match == null) return null;
    var hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    final period = match.group(3)!.toUpperCase();
    if (period == 'PM' && hour != 12) hour += 12;
    if (period == 'AM' && hour == 12) hour = 0;
    return DateTime(day.year, day.month, day.day, hour, minute);
  }

  void reset() {
    state = const AsyncValue.data(
      CalendarSyncResult(status: CalendarSyncStatus.idle),
    );
  }
}
