import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nolmu/nolmu.dart';

void main() {
  final nolmu = Nolmu(subdomain: 'brewbird');

  testWidgets('shows the default texts and calls onSkip', (tester) async {
    var skipped = false;
    await tester.pumpWidget(MaterialApp(
      home: NolmuPasteScreen(nolmu: nolmu, onLink: (_) {}, onSkip: () => skipped = true),
    ));
    expect(find.text('Continue where you left off'), findsOneWidget);
    expect(find.text('Tap Paste to open what you tapped before installing the app.'), findsOneWidget);
    await tester.tap(find.text('Skip'));
    expect(skipped, isTrue);
  });

  testWidgets('uses the custom texts, header and colors', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: NolmuPasteScreen(
        nolmu: nolmu,
        onLink: (_) {},
        onSkip: () {},
        title: 'Your invite is waiting',
        message: 'Tap Paste to join Ana.',
        skipLabel: 'Not now',
        header: const Icon(Icons.local_cafe, key: Key('header')),
        backgroundColor: Colors.black,
        textColor: Colors.white,
      ),
    ));
    expect(find.text('Your invite is waiting'), findsOneWidget);
    expect(find.text('Tap Paste to join Ana.'), findsOneWidget);
    expect(find.text('Not now'), findsOneWidget);
    expect(find.byKey(const Key('header')), findsOneWidget);
    expect(tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor, Colors.black);
    expect(tester.widget<Text>(find.text('Your invite is waiting')).style?.color, Colors.white);
  });
}
