import 'dart:async';

import 'package:client/features/auth/auth_gate.dart';
import 'package:client/features/sounds/app_sounds.dart';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import '../../core/theme/app_theme.dart';

/// First Flutter screen after the native splash: plays the animated logo on
/// the same background colour, then fades into [AuthGate].
class AnimatedSplash extends StatefulWidget {
  const AnimatedSplash({
    super.key,
    this.duration = const Duration(milliseconds: 4800),
    this.next,
  });

  /// How long the splash stays before moving on.
  final Duration duration;

  /// Screen shown afterwards. Defaults to [AuthGate].
  final WidgetBuilder? next;

  @override
  State<AnimatedSplash> createState() => _AnimatedSplashState();
}

class _AnimatedSplashState extends State<AnimatedSplash>
    with SingleTickerProviderStateMixin {
  late final AnimationController textController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  );
  Timer? timer;

  @override
  void initState() {
    super.initState();
    // Intro sound plays alongside the animation.
    AppSounds.playStart();
    // The logo intro (book, moon, sparkles) takes ~1.5s; show the name after.
    Future.delayed(const Duration(milliseconds: 1300), () {
      if (mounted) textController.forward();
    });
    timer = Timer(widget.duration, goNext);
  }

  void goNext() {
    if (!mounted) return;
    // start.wav is longer than the splash: fade it out with the hand-off.
    AppSounds.fadeOutStart();
    final builder = widget.next ?? (_) => const AuthGate();
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 400),
        pageBuilder: (context, _, _) => builder(context),
        transitionsBuilder: (context, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  void dispose() {
    timer?.cancel();
    textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fade = CurvedAnimation(parent: textController, curve: Curves.easeOut);
    return Scaffold(
      // Same colour as flutter_native_splash so the hand-off is seamless.
      backgroundColor: AppColors.teal,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 340x290 canvas: 1.5s intro, then slow idle motion (4.5s).
            Lottie.asset(
              'assets/lottie/splash_logo.json',
              repeat: false,
              width: 260,
              height: 222,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) => const Image(
                image: AssetImage('assets/splashLogo.png'),
                width: 260,
                height: 222,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            FadeTransition(
              opacity: fade,
              child: SlideTransition(
                position: Tween(
                  begin: const Offset(0, 0.3),
                  end: Offset.zero,
                ).animate(fade),
                child: const Column(
                  children: [
                    Text(
                      'Recolly',
                      style: TextStyle(
                        fontFamily: AppTypography.fontFamily,
                        fontSize: 56,
                        fontWeight: FontWeight.w800,
                        color: AppColors.deepSlate,
                        height: 1.1,
                      ),
                    ),
                    SizedBox(height: AppSpacing.xs),
                    Text(
                      'Học đủ, ngủ đủ.',
                      style: TextStyle(
                        fontFamily: AppTypography.fontFamily,
                        fontSize: 16,
                        color: AppColors.deepSlate,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
