import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/checkin_service.dart';

class CheckinState {
  final bool isLoading;
  final String? errorMessage;
  final String? successMessage;

  const CheckinState({
    this.isLoading = false,
    this.errorMessage,
    this.successMessage,
  });

  CheckinState copyWith({
    bool? isLoading,
    String? errorMessage,
    String? successMessage,
  }) => CheckinState(
    isLoading: isLoading ?? this.isLoading,
    errorMessage: errorMessage ?? this.errorMessage,
    successMessage: successMessage ?? this.successMessage,
  );
}

class CheckinNotifier extends Notifier<CheckinState> {
  final _checkinService = CheckinService();

  @override
  CheckinState build() => const CheckinState();

  Future<void> checkinNow(String checkinCode) async {
    state = state.copyWith(
      isLoading: true,
      errorMessage: null,
      successMessage: null,
    );

    try {
      final response = await _checkinService.checkinNow(checkinCode);
      state = state.copyWith(
        isLoading: false,
        successMessage: response.message,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  void reset() => state = const CheckinState();
}

final checkinProvider = NotifierProvider<CheckinNotifier, CheckinState>(() {
  return CheckinNotifier();
});
