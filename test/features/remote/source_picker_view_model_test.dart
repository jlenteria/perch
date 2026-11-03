import 'package:flutter_test/flutter_test.dart';
import 'package:perch/core/errors/tv_exception.dart';
import 'package:perch/core/models/tv_source.dart';
import 'package:perch/features/remote/widgets/source_picker.dart';

void main() {
  const sources = [
    TvSource(id: '3', name: 'HDMI 1'),
    TvSource(id: '4', name: 'HDMI 2'),
  ];

  setUp(TestWidgetsFlutterBinding.ensureInitialized);

  test('a successful fetch clears the loading flag', () async {
    final viewModel = SourcePickerViewModel(
      load: () async => sources,
      select: (_) async {},
    );
    await viewModel.refresh();

    expect(viewModel.isLoading, isFalse);
    expect(viewModel.sources, sources);
    expect(viewModel.error, isNull);
  });

  test('a failed fetch offers a retry', () async {
    final viewModel = SourcePickerViewModel(
      load: () async => throw const TvProtocolException('TV did not respond'),
      select: (_) async {},
    );
    await viewModel.refresh();

    expect(viewModel.sources, isNull);
    expect(viewModel.error, 'TV did not respond');
    expect(viewModel.canRetry, isTrue);
  });

  test('a failed switch keeps the list and closes no dialog', () async {
    final viewModel = SourcePickerViewModel(
      load: () async => sources,
      select: (_) async => throw const TvUnsupportedException('no inputs here'),
    );
    await viewModel.refresh();

    expect(await viewModel.select(sources.first), isFalse);
    expect(viewModel.sources, sources);
    expect(viewModel.error, 'no inputs here');
    // Nothing to retry: tapping another input is the retry.
    expect(viewModel.canRetry, isFalse);
  });

  test('an accepted switch reports success', () async {
    String? selected;
    final viewModel = SourcePickerViewModel(
      load: () async => sources,
      select: (source) async => selected = source.id,
    );
    await viewModel.refresh();

    expect(await viewModel.select(sources.last), isTrue);
    expect(selected, '4');
  });
}
