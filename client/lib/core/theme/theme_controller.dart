import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'app_palette.dart';

/// Holds the user's light / dark / system theme choice and keeps it on the
/// device between launches.
class ThemeController extends ChangeNotifier {
  ThemeController({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const String _storageKey = 'theme_mode';

  final FlutterSecureStorage _storage;
  ThemeMode _mode = ThemeMode.light;

  ThemeMode get mode => _mode;

  /// Reads the saved choice. Keeps light mode if nothing is saved or the
  /// storage cannot be read.
  Future<void> load() async {
    try {
      final saved = await _storage.read(key: _storageKey);
      final mode = ThemeMode.values.where((m) => m.name == saved).firstOrNull;
      if (mode != null && mode != _mode) {
        _mode = mode;
        notifyListeners();
      }
    } on Exception {
      // Keep the default.
    }
  }

  Future<void> setMode(ThemeMode mode) async {
    if (mode == _mode) return;
    _mode = mode;
    notifyListeners();
    try {
      await _storage.write(key: _storageKey, value: mode.name);
    } on Exception {
      // The choice still applies for this session.
    }
  }

  /// The palette for [mode], using [platformBrightness] for [ThemeMode.system].
  static AppPalette paletteFor(ThemeMode mode, Brightness platformBrightness) =>
      switch (mode) {
        ThemeMode.light => AppPalette.light,
        ThemeMode.dark => AppPalette.dark,
        ThemeMode.system =>
          platformBrightness == Brightness.dark
              ? AppPalette.dark
              : AppPalette.light,
      };
}

/// Gives widgets below it access to the [ThemeController].
class ThemeScope extends InheritedNotifier<ThemeController> {
  const ThemeScope({
    super.key,
    required ThemeController controller,
    required super.child,
  }) : super(notifier: controller);

  static ThemeController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<ThemeScope>();
    assert(scope != null, 'No ThemeScope above this context.');
    return scope!.notifier!;
  }

  /// Like [of], but returns null when there is no [ThemeScope], e.g. in
  /// widget tests that pump a screen on its own.
  static ThemeController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ThemeScope>()?.notifier;
}
