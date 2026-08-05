import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../utils/constants.dart';

enum ApiErrorKind {
  unauthorized,
  validation,
  serverError,

  /// Request succeeded at the transport level but the operation itself
  /// failed logically (e.g. /checkin/now returning status: "error").
  logical,
}

class ApiResult<T> {
  final T? data;
  final String? error;
  final ApiErrorKind? errorKind;
  final bool isSuccess;

  const ApiResult.success(this.data)
    : error = null,
      errorKind = null,
      isSuccess = true;

  const ApiResult.failure(this.error, this.errorKind)
    : data = null,
      isSuccess = false;
}

class ApiService {
  String? _token;

  void setToken(String token) => _token = token;
  void clearToken() => _token = null;

  Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    if (_token != null) 'Authorization': 'Bearer $_token',
  };

  Uri _uri(String endpoint) => Uri.parse('${ApiConstants.baseUrl}$endpoint');

  /// `detail` varies in shape across endpoints: a plain string, a nested
  /// object (e.g. login's `{"error": ..., "max_attempts": ...}`), or a
  /// FastAPI 422 validation array of `{loc, msg, ...}` objects.
  String _extractDetailMessage(dynamic body, String fallback) {
    if (body is! Map<String, dynamic>) return fallback;
    final detail = body['detail'];
    if (detail == null) return fallback;
    if (detail is String) return detail;
    if (detail is Map<String, dynamic>) {
      final nested = detail['error'];
      if (nested is String) return nested;
      return fallback;
    }
    if (detail is List && detail.isNotEmpty) {
      final first = detail.first;
      if (first is Map<String, dynamic> && first['msg'] is String) {
        return first['msg'] as String;
      }
    }
    return fallback;
  }

  /// Backend status codes are inconsistent: 401 for expired/invalid
  /// session, 403 when no auth header was sent at all, 422 for validation,
  /// 502 for upstream/scraper errors.
  ApiResult<T> _failureFromResponse<T>(http.Response response) {
    dynamic body;
    try {
      body = jsonDecode(response.body);
    } catch (_) {
      body = null;
    }

    switch (response.statusCode) {
      case 401:
      case 403:
        return ApiResult.failure(
          _extractDetailMessage(body, 'Session expired — please log in again.'),
          ApiErrorKind.unauthorized,
        );
      case 422:
        return ApiResult.failure(
          _extractDetailMessage(body, 'Invalid request.'),
          ApiErrorKind.validation,
        );
      default:
        return ApiResult.failure(
          _extractDetailMessage(body, 'Something went wrong. Please try again.'),
          ApiErrorKind.serverError,
        );
    }
  }

  Future<ApiResult<T>> _guard<T>(
    Future<ApiResult<T>> Function() call,
  ) async {
    try {
      return await call();
    } on SocketException {
      return ApiResult.failure(
        'Could not reach the server. Check your connection.',
        ApiErrorKind.serverError,
      );
    } catch (e) {
      return ApiResult.failure('Unexpected error: $e', ApiErrorKind.serverError);
    }
  }

  Future<ApiResult<Map<String, dynamic>>> login(
    String username,
    String password,
  ) {
    return _guard(() async {
      final response = await http.post(
        _uri(ApiConstants.login),
        headers: _headers,
        body: jsonEncode({'username': username, 'password': password}),
      );
      if (response.statusCode == 200) {
        return ApiResult.success(jsonDecode(response.body) as Map<String, dynamic>);
      }
      return _failureFromResponse(response);
    });
  }

  Future<ApiResult<Map<String, dynamic>>> getProfile() {
    return _guard(() async {
      final response = await http.get(_uri(ApiConstants.profile), headers: _headers);
      if (response.statusCode == 200) {
        return ApiResult.success(jsonDecode(response.body) as Map<String, dynamic>);
      }
      return _failureFromResponse(response);
    });
  }

  Future<ApiResult<Map<String, dynamic>>> getTimetable() {
    return _guard(() async {
      final response = await http.get(_uri(ApiConstants.timetable), headers: _headers);
      if (response.statusCode == 200) {
        return ApiResult.success(jsonDecode(response.body) as Map<String, dynamic>);
      }
      return _failureFromResponse(response);
    });
  }

  Future<ApiResult<Map<String, dynamic>>> getExamTimetable() {
    return _guard(() async {
      final response = await http.get(_uri(ApiConstants.examTimetable), headers: _headers);
      if (response.statusCode == 200) {
        return ApiResult.success(jsonDecode(response.body) as Map<String, dynamic>);
      }
      return _failureFromResponse(response);
    });
  }

  /// Returns a bare JSON array, unlike every other endpoint here.
  Future<ApiResult<List<dynamic>>> getCheckinHistory() {
    return _guard(() async {
      final response = await http.get(_uri(ApiConstants.checkin), headers: _headers);
      if (response.statusCode == 200) {
        return ApiResult.success(jsonDecode(response.body) as List<dynamic>);
      }
      return _failureFromResponse(response);
    });
  }

  /// Always returns 200, even for a rejected code — the real outcome is in
  /// the body's "status" field ("success" | "error" | "warning" | "info").
  Future<ApiResult<Map<String, dynamic>>> checkinNow(String checkinCode) {
    return _guard(() async {
      final response = await http.post(
        _uri(ApiConstants.checkinNow),
        headers: _headers,
        body: jsonEncode({'checkin_code': checkinCode}),
      );
      if (response.statusCode == 200) {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        if (body['status'] == 'success') {
          return ApiResult.success(body);
        }
        return ApiResult.failure(
          body['message'] as String? ?? 'Check-in failed. Please try again.',
          ApiErrorKind.logical,
        );
      }
      return _failureFromResponse(response);
    });
  }

  Future<ApiResult<Map<String, dynamic>>> getAttendance() {
    return _guard(() async {
      final response = await http.get(_uri(ApiConstants.attendance), headers: _headers);
      if (response.statusCode == 200) {
        return ApiResult.success(jsonDecode(response.body) as Map<String, dynamic>);
      }
      return _failureFromResponse(response);
    });
  }

  Future<ApiResult<Map<String, dynamic>>> getExamResults() {
    return _guard(() async {
      final response = await http.get(_uri(ApiConstants.examResults), headers: _headers);
      if (response.statusCode == 200) {
        return ApiResult.success(jsonDecode(response.body) as Map<String, dynamic>);
      }
      return _failureFromResponse(response);
    });
  }

  /// Returns raw PDF bytes, not JSON.
  Future<ApiResult<List<int>>> downloadExamResultsPdf(String url) {
    return _guard(() async {
      final response = await http.get(
        _uri('${ApiConstants.examResultsDownload}?url=${Uri.encodeQueryComponent(url)}'),
        headers: _headers,
      );
      if (response.statusCode == 200) {
        return ApiResult.success(response.bodyBytes);
      }
      return _failureFromResponse(response);
    });
  }

  Future<ApiResult<Map<String, dynamic>>> getFinance() {
    return _guard(() async {
      final response = await http.get(_uri(ApiConstants.finance), headers: _headers);
      if (response.statusCode == 200) {
        return ApiResult.success(jsonDecode(response.body) as Map<String, dynamic>);
      }
      return _failureFromResponse(response);
    });
  }
}
