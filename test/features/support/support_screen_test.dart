import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perch/features/support/support_screen.dart';

void main() {
  testWidgets('shows the voluntary tip copy and the QR code', (tester) async {
    tester.view.physicalSize = const Size(900, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MaterialApp(home: SupportScreen()));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('free, with no ads and no accounts'),
      findsOneWidget,
    );
    expect(find.textContaining('person-to-person transfer'), findsOneWidget);
    expect(find.textContaining('Never required'), findsOneWidget);

    final qr = tester.widget<Image>(find.byType(Image));
    expect((qr.image as AssetImage).assetName, SupportScreen.qrAsset);
    expect(tester.takeException(), isNull);
  });

  test('the QR asset is bundled', () async {
    final data = await rootBundle.load(SupportScreen.qrAsset);
    expect(data.lengthInBytes, greaterThan(0));
  });
}
