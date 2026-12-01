import 'dart:async';

import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

/// One-shot confetti blast from the top of the screen, drawn above
/// everything (dialogs included) and ignoring touches.
class ConfettiBurst extends StatefulWidget {
  const ConfettiBurst({super.key, required this.onDone});

  /// Called once the particles have had time to fall off screen.
  final VoidCallback onDone;

  /// How long the blast keeps emitting particles.
  static const Duration blast = Duration(milliseconds: 900);

  /// How long the overlay stays before it removes itself.
  static const Duration lifetime = Duration(seconds: 4);

  /// Fires a burst over the current screen. Call after opening a dialog so the
  /// confetti lands on top of it.
  static void show(BuildContext context) {
    final overlay = Overlay.of(context, rootOverlay: true);
    late final OverlayEntry entry;
    var removed = false;
    entry = OverlayEntry(
      builder: (_) => ConfettiBurst(
        onDone: () {
          if (removed) return;
          removed = true;
          entry.remove();
        },
      ),
    );
    overlay.insert(entry);
  }

  @override
  State<ConfettiBurst> createState() => _ConfettiBurstState();
}

class _ConfettiBurstState extends State<ConfettiBurst> {
  final controller = ConfettiController(duration: ConfettiBurst.blast);
  Timer? doneTimer;

  @override
  void initState() {
    super.initState();
    controller.play();
    doneTimer = Timer(ConfettiBurst.lifetime, widget.onDone);
  }

  @override
  void dispose() {
    doneTimer?.cancel();
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConfettiWidget(
          confettiController: controller,
          blastDirectionality: BlastDirectionality.explosive,
          shouldLoop: false,
          emissionFrequency: 0.06,
          numberOfParticles: 18,
          minBlastForce: 12,
          maxBlastForce: 32,
          gravity: 0.25,
          minimumSize: const Size(8, 6),
          maximumSize: const Size(16, 10),
          colors: const [
            AppColors.coral,
            AppColors.yellow,
            AppColors.green,
            AppColors.teal,
            AppColors.white,
          ],
        ),
      ),
    );
  }
}
