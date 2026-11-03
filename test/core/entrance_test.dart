import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perch/core/widgets/entrance.dart';

void main() {
  double opacityOf(WidgetTester tester, String text) => tester
      .widget<Opacity>(
        find.ancestor(of: find.text(text), matching: find.byType(Opacity)),
      )
      .opacity;

  Widget page({bool reduceMotion = false}) => MediaQuery(
    data: MediaQueryData(disableAnimations: reduceMotion),
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: Column(
        children: Entrance.stagger(const [Text('first'), Text('second')]),
      ),
    ),
  );

  testWidgets('later siblings enter after earlier ones', (tester) async {
    await tester.pumpWidget(page());
    await tester.pump(const Duration(milliseconds: 60));

    expect(
      opacityOf(tester, 'first'),
      greaterThan(opacityOf(tester, 'second')),
    );

    await tester.pumpAndSettle();
    expect(opacityOf(tester, 'second'), 1);
  });

  testWidgets('reduced motion shows everything at once', (tester) async {
    await tester.pumpWidget(page(reduceMotion: true));

    expect(find.byType(Opacity), findsNothing);
    expect(find.text('second'), findsOneWidget);
  });
}
