import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_navel/smart_navel.dart';

void main() {
  SmartNavigator make() => SmartNavigator(routes: {
        for (final n in ['/', '/a', '/b'])
          n: (_, __) => Scaffold(body: Text(n)),
      });

  Future<SmartNavigator> start(WidgetTester tester) async {
    final nav = make();
    await tester.pumpWidget(SmartApp(nav: nav));
    return nav;
  }

  testWidgets('double tap opens one screen', (tester) async {
    final nav = await start(tester);
    nav.to('/a');
    nav.to('/a');
    await tester.pumpAndSettle();
    expect(nav.stack, ['/', '/a']);
  });

  testWidgets('two taps during a transition do not overlap', (tester) async {
    final nav = await start(tester);
    nav.to('/a');
    nav.to('/b');
    await tester.pumpAndSettle();
    expect(nav.stack, ['/', '/a']);
  });

  testWidgets('open screen is reused', (tester) async {
    final nav = await start(tester);
    for (final n in ['/a', '/b', '/a']) {
      nav.to(n);
      await tester.pumpAndSettle();
    }
    expect(nav.stack, ['/', '/a']);
  });

  testWidgets('returns a typed result and keeps the last screen',
      (tester) async {
    final nav = await start(tester);
    final result = nav.to<String>('/a');
    await tester.pumpAndSettle();
    await nav.back('ok');
    await tester.pumpAndSettle();
    expect(await result, 'ok');
    expect(await nav.back(), isFalse);
    expect(nav.stack, ['/']);
  });
}
