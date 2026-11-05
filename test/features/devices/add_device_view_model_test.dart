import 'package:flutter_test/flutter_test.dart';
import 'package:perch/core/models/tv_brand.dart';
import 'package:perch/core/models/tv_device.dart';
import 'package:perch/core/models/tv_platform.dart';
import 'package:perch/features/devices/widgets/add_device_dialog.dart';

void main() {
  const detected = TvDevice(
    name: 'Detected',
    host: '192.168.1.20',
    platform: TvPlatform.vidaa,
  );

  setUp(TestWidgetsFlutterBinding.ensureInitialized);

  AddDeviceViewModel model(Future<TvDevice?> Function(String host) detect) =>
      AddDeviceViewModel(detect: detect);

  test('an invalid host is refused before anything is probed', () async {
    var probed = false;
    final viewModel = model((_) async {
      probed = true;
      return detected;
    });
    viewModel.hostController.text = '999.1.1';

    expect(await viewModel.submit(), isNull);
    expect(probed, isFalse);
    expect(viewModel.hostError, contains('Enter a valid IP address'));
  });

  test('a chosen platform skips detection', () async {
    final viewModel = model((_) async => null);
    viewModel.hostController.text = '10.0.0.5';
    viewModel.selectPlatform(TvPlatform.samsung);

    final device = await viewModel.submit();
    expect(device?.host, '10.0.0.5');
    expect(device?.platform, TvPlatform.samsung);
    expect(device?.name, TvPlatform.samsung.defaultDeviceName);
  });

  test('a brand choice uses its platform without probing', () async {
    var probed = false;
    final viewModel = model((_) async {
      probed = true;
      return detected;
    });
    viewModel.hostController.text = '10.0.0.5';
    viewModel.selectBrand(TvBrand.haier);

    final device = await viewModel.submit();
    expect(probed, isFalse);
    expect(device?.platform, TvPlatform.androidTv);
    expect(device?.brand, TvBrand.haier);
    expect(device?.name, 'Haier TV');
  });

  test('choosing a platform clears the brand', () {
    final viewModel = model((_) async => null);
    viewModel.selectBrand(TvBrand.smartTv);
    expect(viewModel.brand, TvBrand.smartTv);
    expect(viewModel.platform, TvPlatform.eshare);

    viewModel.selectPlatform(TvPlatform.roku);
    expect(viewModel.brand, isNull);
    expect(viewModel.platform, TvPlatform.roku);
  });

  test('auto-detect keeps a typed name', () async {
    final viewModel = model((_) async => detected);
    viewModel.hostController.text = '192.168.1.20';
    viewModel.nameController.text = 'Bedroom';

    expect(await viewModel.submit(), detected.copyWith(name: 'Bedroom'));
  });

  test('an unrecognised host explains what to try next', () async {
    final viewModel = model((_) async => null);
    viewModel.hostController.text = '192.168.1.99';

    expect(await viewModel.submit(), isNull);
    expect(viewModel.detectionError, contains('192.168.1.99'));
    expect(viewModel.isDetecting, isFalse);
  });
}
