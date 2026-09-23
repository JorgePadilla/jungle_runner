import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jungle_runner/widgets/animated_button.dart';

void main() {
  testWidgets('AnimatedButton ignores rapid repeated taps', (tester) async {
    var tapCount = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: AnimatedButton(
              label: 'PLAY',
              onTap: () => tapCount++,
            ),
          ),
        ),
      ),
    );

    final button = find.text('PLAY');
    await tester.tap(button);
    await tester.tap(button);
    await tester.tap(button);
    await tester.pump();

    expect(tapCount, 1);

    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    await tester.tap(button);
    await tester.pump();

    expect(tapCount, 2);
  });
}
