import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/api_service.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/finance_models.dart';

final financeProvider = AsyncNotifierProvider<FinanceNotifier, FinanceResponse>(
  FinanceNotifier.new,
);

class FinanceNotifier extends AsyncNotifier<FinanceResponse> {
  @override
  Future<FinanceResponse> build() => _fetch();

  Future<FinanceResponse> _fetch() async {
    final api = ref.read(apiServiceProvider);
    final result = await api.getFinance();

    if (result.isSuccess) {
      return FinanceResponse.fromJson(result.data!);
    }

    if (result.errorKind == ApiErrorKind.unauthorized) {
      await ref.read(authProvider.notifier).handleUnauthorized();
    }

    throw FinanceException(result.error ?? 'Failed to load finance data.', result.errorKind);
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(_fetch);
  }
}

class FinanceException implements Exception {
  final String message;
  final ApiErrorKind? errorKind;

  FinanceException(this.message, this.errorKind);

  @override
  String toString() => message;
}
