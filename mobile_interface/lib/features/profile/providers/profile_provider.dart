import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/api_service.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/profile_model.dart';

final profileProvider = AsyncNotifierProvider<ProfileNotifier, ProfileModel>(
  ProfileNotifier.new,
);

class ProfileNotifier extends AsyncNotifier<ProfileModel> {
  @override
  Future<ProfileModel> build() => _fetch();

  Future<ProfileModel> _fetch() async {
    final api = ref.read(apiServiceProvider);
    final result = await api.getProfile();

    if (result.isSuccess) {
      return ProfileModel.fromJson(result.data!);
    }

    if (result.errorKind == ApiErrorKind.unauthorized) {
      await ref.read(authProvider.notifier).handleUnauthorized();
    }

    throw ProfileException(result.error ?? 'Failed to load profile.', result.errorKind);
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(_fetch);
  }
}

class ProfileException implements Exception {
  final String message;
  final ApiErrorKind? errorKind;

  ProfileException(this.message, this.errorKind);

  @override
  String toString() => message;
}
