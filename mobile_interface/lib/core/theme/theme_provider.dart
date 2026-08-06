import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/providers/auth_provider.dart';

const _themeModeStorageKey = 'theme_mode';

final themeModeProvider = AsyncNotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

class ThemeModeNotifier extends AsyncNotifier<ThemeMode> {
  @override
  Future<ThemeMode> build() async {
    final storage = ref.read(secureStorageProvider);
    final stored = await storage.read(key: _themeModeStorageKey);
    return stored == 'dark' ? ThemeMode.dark : ThemeMode.light;
  }

  Future<void> setDark(bool isDark) async {
    final mode = isDark ? ThemeMode.dark : ThemeMode.light;
    state = AsyncValue.data(mode);
    final storage = ref.read(secureStorageProvider);
    await storage.write(key: _themeModeStorageKey, value: isDark ? 'dark' : 'light');
  }
}
