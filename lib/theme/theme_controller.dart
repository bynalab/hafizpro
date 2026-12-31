import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hafiz_test/features/settings/data/settings_repository.dart';
import 'package:hafiz_test/services/analytics_service.dart';

final themeProvider =
    NotifierProvider<ThemeController, ThemeMode>(ThemeController.new);

class ThemeController extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ref.watch(settingsRepositoryProvider).themeMode;

  Future<void> choose(ThemeMode mode) async {
    AnalyticsService.trackSettingsChanged('theme', state.name, mode.name);
    state = mode;
    await ref.read(settingsRepositoryProvider).setThemeMode(mode);
  }
}
