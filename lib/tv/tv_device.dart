import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Hardware traits of the running device, read once at startup from the
/// Android host (`MainActivity`). Other platforms keep the phone defaults.
class DeviceTraits {
  final bool isTelevision;
  final bool hasMicrophone;
  final bool hasTouchscreen;

  const DeviceTraits({
    this.isTelevision = false,
    this.hasMicrophone = true,
    this.hasTouchscreen = true,
  });

  /// Lets the TV layout be exercised on a phone or emulator:
  /// `flutter run --dart-define=FORCE_TV=true`.
  static const bool _forceTv = bool.fromEnvironment('FORCE_TV');

  static const MethodChannel _channel = MethodChannel('hafiz_pro/device');

  static DeviceTraits _current = const DeviceTraits(isTelevision: _forceTv);
  static DeviceTraits get current => _current;

  @visibleForTesting
  static set current(DeviceTraits value) => _current = value;

  static Future<void> init() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      final raw =
          await _channel.invokeMapMethod<String, Object?>('getDeviceTraits');
      if (raw == null) return;
      _current = DeviceTraits(
        isTelevision: _forceTv || raw['isTelevision'] == true,
        hasMicrophone: raw['hasMicrophone'] != false,
        hasTouchscreen: raw['hasTouchscreen'] != false,
      );
    } on PlatformException catch (e) {
      debugPrint('DeviceTraits: $e');
    } on MissingPluginException {
      // Host without the channel: keep the phone layout.
    }
  }
}
