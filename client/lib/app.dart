import 'package:client/data/data.dart';
import 'package:client/features/welcome_screens/animated_splash.dart';
import 'package:flutter/material.dart';

import 'core/di/repository_scope.dart';
import 'core/theme/app_theme.dart';

class RecollyApp extends StatefulWidget {
  const RecollyApp({super.key, this.repositories, this.themeController});

  final AppRepositories? repositories;
  final ThemeController? themeController;

  @override
  State<RecollyApp> createState() => _RecollyAppState();
}

class _RecollyAppState extends State<RecollyApp> with WidgetsBindingObserver {
  late final AppRepositories _repositories =
      widget.repositories ?? AppRepositories.fromEnvironment();
  late final ThemeController _themeController =
      widget.themeController ?? (ThemeController()..load());

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _themeController.addListener(_onThemeChanged);
  }

  @override
  void dispose() {
    _themeController.removeListener(_onThemeChanged);
    WidgetsBinding.instance.removeObserver(this);
    if (widget.themeController == null) _themeController.dispose();
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() {
    if (_themeController.mode == ThemeMode.system) _onThemeChanged();
  }

  void _onThemeChanged() {
    if (!mounted) return;
    setState(() {});
    // AppColors are read at build time, so every widget has to rebuild to
    // pick up the new palette, including const widgets that would otherwise
    // be skipped. State (open routes, scroll position) is kept.
    void markDirty(Element element) {
      element.markNeedsBuild();
      element.visitChildren(markDirty);
    }

    (context as Element).visitChildren(markDirty);
  }

  @override
  Widget build(BuildContext context) {
    final palette = ThemeController.paletteFor(
      _themeController.mode,
      MediaQuery.platformBrightnessOf(context),
    );
    return ThemeScope(
      controller: _themeController,
      child: RepositoryScope(
        repositories: _repositories,
        child: MaterialApp(
          title: 'Recolly',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.forPalette(palette),
          // Colors switch at once, so the Material theme should too.
          themeAnimationDuration: Duration.zero,
          home: const AnimatedSplash(),
        ),
      ),
    );
  }
}
