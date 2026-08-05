import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/profile_model.dart';
import '../services/profile_service.dart';

class ProfileState {
  final bool isLoading;
  final ProfileModel? profile;
  final String? errorMessage;

  const ProfileState({this.isLoading = false, this.profile, this.errorMessage});

  ProfileState copyWith({
    bool? isLoading,
    ProfileModel? profile,
    String? errorMessage,
  }) => ProfileState(
    isLoading: isLoading ?? this.isLoading,
    profile: profile ?? this.profile,
    errorMessage: errorMessage ?? this.errorMessage,
  );
}

class ProfileNotifier extends Notifier<ProfileState> {
  final _profileService = ProfileService();

  @override
  ProfileState build() {
    // Auto-fetch when provider is first accessed
    Future.microtask(() => fetchProfile());
    return const ProfileState(isLoading: true);
  }

  Future<void> fetchProfile() async {
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      final profile = await _profileService.getProfile();
      state = state.copyWith(isLoading: false, profile: profile);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }
}

final profileProvider = NotifierProvider<ProfileNotifier, ProfileState>(() {
  return ProfileNotifier();
});
