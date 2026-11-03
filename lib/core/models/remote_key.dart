/// Platform-independent remote control buttons. Each platform driver maps
/// these to its own key codes.
enum RemoteKey {
  power,
  input,
  up,
  down,
  left,
  right,
  ok,
  back,
  home,
  menu,
  exit,
  info,
  volumeUp,
  volumeDown,
  mute,
  channelUp,
  channelDown,
  num0,
  num1,
  num2,
  num3,
  num4,
  num5,
  num6,
  num7,
  num8,
  num9;

  /// Name used when telling the user a button is unavailable, so it is worded
  /// the same everywhere instead of next to each widget.
  String get label => switch (this) {
    RemoteKey.power => 'Power',
    RemoteKey.input => 'Source',
    RemoteKey.up => 'Up',
    RemoteKey.down => 'Down',
    RemoteKey.left => 'Left',
    RemoteKey.right => 'Right',
    RemoteKey.ok => 'OK',
    RemoteKey.back => 'Back',
    RemoteKey.home => 'Home',
    RemoteKey.menu => 'Menu',
    RemoteKey.exit => 'Exit',
    RemoteKey.info => 'Info',
    RemoteKey.volumeUp => 'Volume up',
    RemoteKey.volumeDown => 'Volume down',
    RemoteKey.mute => 'Mute',
    RemoteKey.channelUp => 'Channel up',
    RemoteKey.channelDown => 'Channel down',
    RemoteKey.num0 => 'Number 0',
    RemoteKey.num1 => 'Number 1',
    RemoteKey.num2 => 'Number 2',
    RemoteKey.num3 => 'Number 3',
    RemoteKey.num4 => 'Number 4',
    RemoteKey.num5 => 'Number 5',
    RemoteKey.num6 => 'Number 6',
    RemoteKey.num7 => 'Number 7',
    RemoteKey.num8 => 'Number 8',
    RemoteKey.num9 => 'Number 9',
  };

  static RemoteKey digit(int value) {
    RangeError.checkValueInInterval(value, 0, 9, 'value');
    return RemoteKey.values.byName('num$value');
  }
}
