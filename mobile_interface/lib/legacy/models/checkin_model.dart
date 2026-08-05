class CheckinResponse {
  final String message;

  CheckinResponse({required this.message});

  factory CheckinResponse.fromJson(Map<String, dynamic> json) =>
      CheckinResponse(message: json['message'] ?? '');
}
