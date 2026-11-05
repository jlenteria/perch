# Perch: Universal TV Remote

Flutter remote control for smart TVs over the local network. No cloud, no account: the
app discovers TVs on the same Wi-Fi and talks to them directly.

## Supported platforms

| Platform | Brands | Transport |
| --- | --- | --- |
| VIDAA | DeVant, Hisense | MQTT on tcp/36669 |
| Android TV / Google TV | Haier, Sony, TCL, Xiaomi, Philips, Chromecast, ... | Android TV Remote v2, tls/6467 (pairing) + tls/6466 |
| Roku | Roku TVs, TCL Roku, Haier Roku | ECP HTTP on tcp/8060 |
| Samsung Tizen | Samsung (2016+) | WebSocket tls/8002, ws/8001 |
| LG webOS | LG | SSAP WebSocket tls/3001, ws/3000 |
| EShare Smart TV | Haier (e.g. LE50K7500D), generic SMART TV (CVTE boards) | EShare text commands on tcp/8121 |

Discovery probes each platform's ports across the local /24 subnet. TVs can also be
added by IP address with automatic or manual platform selection. Haier models run
Android TV, Roku or EShareServer, and the scanner picks the right one; the Haier
shortcut assumes Android TV and the Smart TV shortcut assumes EShare. EShare keys are
Android key codes sent as `KEYEVENT\r\n<code>\r\n\r\n`; the HTTP `keycode_control`
endpoint on tcp/8000 answers OK but does nothing, so it is only used for the TV's
name. The complete port list per platform lives in
`lib/platforms/platform_ports.dart` and is shown in About.

## Architecture

```
lib/
  core/                  platform-agnostic domain
    models/              TvDevice, TvPlatform, TvBrand, RemoteKey, TvSource
    errors/              sealed TvException hierarchy
    tv_controller.dart   shared connection lifecycle + error normalisation
  platforms/             one folder per TV platform
    tv_platform_driver.dart   contract: discovery ports, name lookup, controller factory
    platform_registry.dart    single place to register a platform
    <platform>/          controller + driver (+ protocol/, security/ for Android TV)
  discovery/             subnet scanning
  data/                  device persistence (SharedPreferences)
  shared/network/        TCP/HTTP/WebSocket helpers
  features/              one folder per screen: stateless widget + view model
    devices/             devices_screen.dart + devices_screen_view_model.dart
    remote/              remote_screen.dart + remote_screen_view_model.dart
    about/               app information, supported platforms and ports, licences
    support/             voluntary tip page (QR Ph)
```

Adding a platform means implementing `TvPlatformDriver` and one `TvController`, then
adding the driver to `PlatformRegistry.drivers`. Nothing else changes: discovery,
storage, error handling and UI are shared.

Every screen is a `StatelessWidget`; the state sits beside it in a `ChangeNotifier`
view model (`<feature>_screen_view_model.dart`) that the screen hands to a
`ChangeNotifierProvider`, so it is disposed with the route. Widgets that only animate
themselves — `RemoteButton`'s press and hold-repeat, the status dot's pulse — stay
stateful, because that state is meaningless once the widget is gone.

## Connection lifecycle

`TvController` owns status (`disconnected` → `connecting`/`pairing` → `connected`/`failed`),
prevents concurrent connects, normalises errors into `TvException` subtypes and closes
the transport whenever a command fails. Drivers only implement `openConnection`,
`transmit` and `closeConnection`.

Everything beyond a key press is an opt-in capability that defaults to "this TV cannot do
that": `supportsKey` (derived from the driver's own key table, so a button the platform
lacks is faded on the remote and explained when tapped), `supportsApp` with `launchApp`
for the Netflix and YouTube shortcuts, and `supportsSources` with
`fetchSources`/`selectSource` for TVs that list their inputs. VIDAA is that case: it has
no source key over MQTT, so the remote screen requests `ui_service/actions/sourcelist`,
reads the reply back on the TV's mobile topic and switches with
`ui_service/actions/changesource`, which the TV applies without answering.

## App shortcuts

The remote's Netflix and YouTube keys launch the app over each platform's own channel:

| Platform | Request |
| --- | --- |
| VIDAA | MQTT `ui_service/actions/launchapp` with `{"name", "urlType": 37, "url"}` |
| Android TV | Remote v2 `remote_app_link_launch_request` (field 90) with the app's link |
| Roku | ECP `POST /launch/12` (Netflix), `/launch/837` (YouTube) |
| Samsung Tizen | `ms.channel.emit` → `ed.apps.launch` with the Tizen app ID |
| LG webOS | SSAP `ssap://system.launcher/launch` with `netflix` / `youtube.leanback.v4` |
| EShare | `STARTAPPEVNET` with the Android package (TV and phone builds both sent) |

An app the TV reports as missing (Roku answers 404) is explained without dropping the
session.

## Design

The UI follows the "Obsidian Signal" system: one dark theme (`lib/core/theme/perch_theme.dart`)
with slate surfaces, blue for focus, cyan for connectivity and rose for power and faults.
Manrope, Hanken Grotesk and JetBrains Mono are bundled under `assets/fonts` (SIL OFL,
listed on the licences page) so nothing is fetched at runtime. Everything shown is real
state: the TV's name, platform, address and connection status, the scanned /24 range,
the app version, and — on VIDAA — whether the TV sees a signal on each input.

## Development

```bash
make setup          # flutter pub get
make check          # analyze + format-check + test
make run            # flutter run (DEVICE=<id> to target a device)
make run-macos      # flutter run -d macos
make build          # macOS release bundle
make install-macos  # build, then replace and relaunch /Applications/perch.app
make build-android  # release APK, copied to Perch-<version>.apk (from pubspec)
make build-ios      # release iOS build
make install        # build + install for whatever is attached: a phone first, else this desktop
make install-android  # adb install -r the release APK and start it (DEVICE=<serial>)
make install-ios      # flutter install the release build (DEVICE=<id>)
make icons          # regenerate the launcher and splash artwork
```

Every launcher and launch-screen PNG is generated by
`scripts/generate_icons.py`, which draws the mark at 4x and downsamples it, so
the art is reproducible instead of hand-touched. The mark is the name made
literal, a bird perched on a TV, and every asset is cut from that one glyph:
full-bleed squares for iOS (which masks them itself), an inset tile for macOS,
an adaptive icon with a themed monochrome layer for Android, and the bare mark
on the app's dark canvas for the launch screens. `splash_logo.png` is 288dp per
density with the art inside the 192dp circle Android 12+ masks splash icons
to, so the system splash, the legacy Android splash and the iOS launch screen
all show the same picture. `python3 scripts/generate_icons.py --preview DIR`
renders contact sheets without touching the project.

Or invoke Flutter directly:

```bash
flutter pub get
flutter analyze
flutter test
flutter run -d macos      # or an attached device
```

## Known limitations

- Powering a TV **on** over Wi-Fi is not supported (power can only be sent while awake).
- VIDAA firmware requiring mutual TLS is not supported.
- Text entry from the phone is not supported; use the TV's on-screen keyboard with the D-pad.
- The number pad is for channel entry on Live TV. Digits do not type into app search
  fields (YouTube and the like) — those platforms have no text-over-remote path.
- Roku's Input jumps straight to HDMI 1 instead of opening an input menu.
- Pairing credentials are stored in shared preferences, not secure storage.
