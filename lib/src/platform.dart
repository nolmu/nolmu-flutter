import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// The native side of the SDK (Kotlin on Android, Swift on iOS).
///
/// Replace it with a fake in tests through `Nolmu(platform: ...)`.
class NolmuPlatform {
  /// Creates the bridge to the native plugin.
  const NolmuPlatform();

  static const _channel = MethodChannel('com.nolmu/nolmu');

  /// Returns `true` the first time it is called after install, `false`
  /// afterwards. The flag is stored natively and survives restarts.
  ///
  /// Returns `false` where the native plugin isn't available (web, desktop).
  Future<bool> consumeFirstRun() async {
    try {
      return await _channel.invokeMethod<bool>('consumeFirstRun') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  /// Reads the Google Play install referrer (Android only).
  ///
  /// Returns `null` on iOS, when Google Play is unavailable, or on error.
  Future<String?> installReferrer() async {
    if (defaultTargetPlatform != TargetPlatform.android) return null;
    try {
      return await _channel.invokeMethod<String>('getInstallReferrer');
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  /// Whether the clipboard probably holds a web URL (iOS only).
  ///
  /// Uses `UIPasteboard.detectPatterns`, which does not read the clipboard
  /// and shows no prompt. Returns `false` on Android.
  Future<bool> clipboardHasProbableWebUrl() async {
    if (defaultTargetPlatform != TargetPlatform.iOS) return false;
    try {
      return await _channel.invokeMethod<bool>('hasProbableWebURL') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}
