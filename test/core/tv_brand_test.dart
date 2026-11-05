import 'package:flutter_test/flutter_test.dart';
import 'package:perch/core/models/tv_brand.dart';

void main() {
  group('TvBrand.fromName', () {
    test('recognises Haier in a product name', () {
      expect(TvBrand.fromName('Haier Smart TV'), TvBrand.haier);
      expect(TvBrand.fromName('HAIER LE43K6600G'), TvBrand.haier);
    });

    test('recognises a generic Smart TV name', () {
      expect(TvBrand.fromName('SMART TV'), TvBrand.smartTv);
      expect(TvBrand.fromName('Smart-TV'), TvBrand.smartTv);
    });

    test('does not mistake another brand for a generic Smart TV', () {
      expect(TvBrand.fromName('Samsung Smart TV'), isNull);
      expect(TvBrand.fromName('Living room'), isNull);
      expect(TvBrand.fromName(null), isNull);
    });
  });
}
