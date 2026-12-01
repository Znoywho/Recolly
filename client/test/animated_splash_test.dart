import 'package:client/features/welcome_screens/animated_splash.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lottie/lottie.dart';

void main() {
  testWidgets('plays the Lottie logo, then moves to the next screen', (
    tester,
  ) async {
    // Pump in fake time so the splash timer runs on the test clock.
    await tester.pumpWidget(
      MaterialApp(
        home: AnimatedSplash(
          duration: const Duration(seconds: 1),
          next: (_) => const Scaffold(body: Text('next screen')),
        ),
      ),
    );
    // Give the asset loader real time to parse the JSON.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(LottieBuilder), findsOneWidget);
    expect(find.text('Recolly'), findsOneWidget);
    // The PNG fallback only appears if the animation fails to load.
    expect(find.byType(Image), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('next screen'), findsOneWidget);
    expect(find.byType(AnimatedSplash), findsNothing);
  });
}
