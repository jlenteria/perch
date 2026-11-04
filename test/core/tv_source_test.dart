import 'package:flutter_test/flutter_test.dart';
import 'package:perch/core/models/tv_source.dart';

void main() {
  test('reads a flat array of sources', () {
    const reply = '''
      [
        {"sourceid":"1","sourcename":"DTV","displayname":"Live TV"},
        {"sourceid":"2","sourcename":"CVBS","displayname":"AV"}
      ]
    ''';

    expect(TvSource.parse(reply), const [
      TvSource(id: '1', name: 'Live TV'),
      TvSource(id: '2', name: 'AV'),
    ]);
  });

  test('falls back to the internal name when there is no display name', () {
    const reply = '[{"sourceid":"3","sourcename":"HDMI30000"}]';

    expect(TvSource.parse(reply), const [TvSource(id: '3', name: 'HDMI30000')]);
  });

  test(
    'unwraps a sourcelist object without listing the current source twice',
    () {
      const reply = '''
      [{
        "currentsource": {"sourceid":"1","sourcename":"DTV"},
        "sourcelist": [
          {"sourceid":"1","sourcename":"DTV","displayname":"Live TV"},
          {"sourceid":"6","sourcename":"HDMI60000","displayname":"HDMI 2"}
        ]
      }]
    ''';

      expect(TvSource.parse(reply), const [
        TvSource(id: '1', name: 'Live TV'),
        TvSource(id: '6', name: 'HDMI 2'),
      ]);
    },
  );

  test('falls back to the internal name when the display name is blank', () {
    const reply = '[{"sourceid":"3","sourcename":"HDMI1","displayname":""}]';

    expect(TvSource.parse(reply), const [TvSource(id: '3', name: 'HDMI1')]);
  });

  test('reads camelCase keys', () {
    const reply = '[{"sourceId":"5","displayName":"HDMI 3","isSignal":1}]';

    expect(TvSource.parse(reply), const [
      TvSource(id: '5', name: 'HDMI 3', hasSignal: true),
    ]);
  });

  test('unwraps a list sent as a JSON-encoded string', () {
    const reply = r'"[{\"sourceid\":\"1\",\"displayname\":\"Live TV\"}]"';

    expect(TvSource.parse(reply), const [TvSource(id: '1', name: 'Live TV')]);
  });

  test('does not mistake a nested array inside an entry for the list', () {
    const reply = '''
      [
        {"sourceid":"1","displayname":"TV","tags":[{"a":1}]},
        {"sourceid":"2","displayname":"AV"}
      ]
    ''';

    expect(TvSource.parse(reply), const [
      TvSource(id: '1', name: 'TV'),
      TvSource(id: '2', name: 'AV'),
    ]);
  });

  test('accepts numeric source ids', () {
    const reply = '[{"sourceid":4,"sourcename":"HDMI40000"}]';

    expect(TvSource.parse(reply), const [TvSource(id: '4', name: 'HDMI40000')]);
  });

  test('drops entries the TV did not describe', () {
    const reply = '''
      [
        {"sourcename":"HDMI50000"},
        {"sourceid":"9","sourcename":""},
        {"sourceid":"10","displayname":"USB"},
        "not an object"
      ]
    ''';

    expect(TvSource.parse(reply), const [TvSource(id: '10', name: 'USB')]);
  });

  test('answers nothing usable for a reply that is not a source list', () {
    for (final reply in ['', 'nope', 'null', '[]', '{}', '{"error":1}']) {
      expect(TvSource.parse(reply), isEmpty, reason: 'reply: $reply');
    }
  });

  test('reads whether the TV sees a signal on each input', () {
    const reply = '''
      [
        {"sourceid":"4","displayname":"HDMI 2","is_signal":"1"},
        {"sourceid":"1","displayname":"AV","is_signal":"0"},
        {"sourceid":"0","displayname":"TV"}
      ]
    ''';

    expect(TvSource.parse(reply).map((s) => s.hasSignal), [true, false, null]);
  });
}
