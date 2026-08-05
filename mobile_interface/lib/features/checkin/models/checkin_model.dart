/// `status` is what distinguishes a real success from the backend's
/// 200-but-rejected quirk — must not be dropped in favor of `message` alone.
class CheckinResult {
  final String status;
  final String message;

  CheckinResult({required this.status, required this.message});

  factory CheckinResult.fromJson(Map<String, dynamic> json) {
    return CheckinResult(
      status: json['status'] ?? '',
      message: json['message'] ?? '',
    );
  }

  bool get isSuccess => status == 'success';
}
